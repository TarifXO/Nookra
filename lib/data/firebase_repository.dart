import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../domain/models.dart';
import 'commerce_repository.dart';

/// Spark-compatible commerce: every client write is validated by firestore.rules.
class FirebaseRepository implements CommerceRepository {
  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;
  bool _admin = false;
  @override
  bool get isDemo => false;

  Future<void> refreshIdentity({bool forceRefresh = true}) async {
    try {
      final user = await _auth.authStateChanges().first.timeout(
        const Duration(seconds: 3),
      );
      final token = await user
          ?.getIdTokenResult(forceRefresh)
          .timeout(const Duration(seconds: 3));
      _admin = token?.claims?['admin'] == true;
    } catch (_) {
      _admin = false;
      if (forceRefresh) rethrow;
      // Offline startup can use the cached public catalog; privileged access stays closed.
    }
  }

  @override
  StoreIdentity? get identity {
    final user = _auth.currentUser;
    return user == null
        ? null
        : StoreIdentity(
            user.uid,
            user.email ?? '',
            admin: _admin,
            displayName: user.displayName ?? '',
          );
  }

  @override
  Stream<List<Product>> watchProducts() => _db
      .collection('products')
      .where('active', isEqualTo: true)
      .snapshots()
      .map(
        (snapshot) => snapshot.docs
            .map((doc) => Product.fromJson(doc.id, doc.data()))
            .toList(),
      );
  @override
  Stream<List<Product>> watchManagedProducts() => _db
      .collection('products')
      .snapshots()
      .map(
        (snapshot) => snapshot.docs
            .map((doc) => Product.fromJson(doc.id, doc.data()))
            .toList(),
      );

  Map<String, dynamic> _orderData(Map<String, dynamic> data) {
    final timestamp = data['createdAt'];
    return {
      ...data,
      if (timestamp is Timestamp)
        'createdAt': timestamp.toDate().toIso8601String(),
    };
  }

  @override
  Stream<List<StoreOrder>> watchOrders({bool merchant = false}) {
    final user = _auth.currentUser;
    if (user == null) return Stream.value([]);
    Query<Map<String, dynamic>> query = _db.collection('orders');
    if (!merchant) query = query.where('userId', isEqualTo: user.uid);
    return query
        .orderBy('createdAt', descending: true)
        .limit(100)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => StoreOrder.fromJson(doc.id, _orderData(doc.data())))
              .toList(),
        );
  }

  @override
  Future<void> signIn(String email, String password) async {
    await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await refreshIdentity();
  }

  @override
  Future<void> register(
    String email,
    String password, {
    required String displayName,
  }) async {
    final name = normalizeDisplayName(displayName);
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await credential.user!.updateDisplayName(name);
    await credential.user!.reload();
    await refreshIdentity();
  }

  @override
  Future<void> updateDisplayName(String displayName) async {
    final name = normalizeDisplayName(displayName);
    final user = _auth.currentUser;
    if (user == null) throw FirebaseAuthException(code: 'unauthenticated');
    await user.updateDisplayName(name);
    await user.reload();
  }

  @override
  Future<void> resetPassword(String email) =>
      _auth.sendPasswordResetEmail(email: email.trim());
  @override
  Future<void> signOut() async {
    await _auth.signOut();
    _admin = false;
  }

  @override
  Future<void> deleteAccount() async {
    final user = _auth.currentUser;
    if (user == null) return;
    // Verify recency before redacting. Never remove a live account's data silently.
    final token = await user.getIdTokenResult(true);
    final signedInAt = token.authTime;
    if (signedInAt == null ||
        DateTime.now().difference(signedInAt) > const Duration(minutes: 5)) {
      throw FirebaseAuthException(code: 'requires-recent-login');
    }
    for (;;) {
      final orders = await _db
          .collection('orders')
          .where('userId', isEqualTo: user.uid)
          .limit(200)
          .get();
      if (orders.docs.isEmpty) break;
      final batch = _db.batch();
      for (final order in orders.docs) {
        batch.update(order.reference, {
          'userId': 'deleted',
          'accountDeleted': true,
          'address': {'name': '', 'phone': '', 'city': '', 'street': ''},
          'fingerprint': FieldValue.delete(),
        });
      }
      await batch.commit();
    }
    // The opaque checkout counter is retained to prevent resetting abuse limits.
    await user.delete();
    await signOut();
  }

  @override
  Future<StoreOrder> checkout({
    required List<CartLine> lines,
    required DeliveryAddress address,
    required String coupon,
    required String requestId,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw FirebaseAuthException(code: 'unauthenticated');
    if (lines.isEmpty || lines.length > 8) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: 'bag-limit',
        message: 'Use 1–8 distinct pieces per order.',
      );
    }
    final code = coupon.trim().toUpperCase();
    if (code.isNotEmpty && code != 'WELCOME10') {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: 'invalid-coupon',
      );
    }
    final sorted = [...lines]
      ..sort((a, b) => a.product.id.compareTo(b.product.id));
    final fingerprint = sha256
        .convert(
          utf8.encode(
            jsonEncode({
              'uid': user.uid,
              'items': sorted.map((line) => line.toJson()).toList(),
              'address': address.toJson(),
              'coupon': code,
            }),
          ),
        )
        .toString();
    final ref = _db.collection('orders').doc('NK-$requestId');
    final rateRef = _db.doc('users/${user.uid}/private/checkout');
    return _db.runTransaction((transaction) async {
      final previous = await transaction.get(ref);
      if (previous.exists) {
        if (previous.data()!['fingerprint'] != fingerprint) {
          throw FirebaseException(
            plugin: 'cloud_firestore',
            code: 'failed-precondition',
          );
        }
        return StoreOrder.fromJson(ref.id, _orderData(previous.data()!));
      }
      final rate = await transaction.get(rateRef);
      final refs = sorted
          .map((line) => _db.collection('products').doc(line.product.id))
          .toList();
      final snapshots = await Future.wait(refs.map(transaction.get));
      final fresh = <CartLine>[];
      for (var i = 0; i < sorted.length; i++) {
        final snapshot = snapshots[i];
        if (!snapshot.exists) {
          throw FirebaseException(
            plugin: 'cloud_firestore',
            code: 'unavailable-product',
          );
        }
        final product = Product.fromJson(snapshot.id, snapshot.data()!);
        if (!product.active ||
            sorted[i].quantity < 1 ||
            sorted[i].quantity > 20 ||
            product.stock < sorted[i].quantity) {
          throw FirebaseException(
            plugin: 'cloud_firestore',
            code: 'unavailable-product',
          );
        }
        fresh.add(CartLine(product, sorted[i].quantity));
      }
      final quote = quoteCart(fresh, code);
      final now = DateTime.now();
      final window = rate.data()?['windowStart'];
      final sameHour =
          window is Timestamp &&
          now.difference(window.toDate()) < const Duration(hours: 1);
      final count = sameHour ? (rate.data()?['count'] as int? ?? 0) : 0;
      if (count >= 20) {
        throw FirebaseException(plugin: 'cloud_firestore', code: 'order-limit');
      }
      final items = fresh
          .map(
            (line) => <String, dynamic>{
              ...line.toJson(),
              'priceMinor': line.product.priceMinor,
              'nameAr': line.product.nameAr,
              'nameEn': line.product.nameEn,
            },
          )
          .toList();
      final data = <String, dynamic>{
        'schemaVersion': 2,
        'requestId': requestId,
        'fingerprint': fingerprint,
        'items': items,
        'userId': user.uid,
        'address': address.toJson(),
        'status': 'placed',
        'coupon': code,
        'currency': 'EGP',
        'paymentMethod': 'cash_on_delivery',
        'subtotalMinor': quote.subtotalMinor,
        'discountMinor': quote.discountMinor,
        'shippingMinor': quote.shippingMinor,
        'totalMinor': quote.totalMinor,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };
      for (var i = 0; i < fresh.length; i++) {
        transaction.update(refs[i], {
          'stock': fresh[i].product.stock - fresh[i].quantity,
          'stockOrderId': ref.id,
          'stockOrderIndex': i,
          'stockUpdatedAt': FieldValue.serverTimestamp(),
        });
      }
      transaction.set(ref, data);
      transaction.set(rateRef, {
        'count': count + 1,
        'orderId': ref.id,
        'windowStart': sameHour ? window : FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return StoreOrder.fromJson(ref.id, {
        ...data,
        'createdAt': now.toIso8601String(),
      });
    }, timeout: const Duration(seconds: 25));
  }

  @override
  Future<void> saveProduct(Product product, {int? expectedStock}) =>
      _db.runTransaction((transaction) async {
        final ref = _db.collection('products').doc(product.id);
        final current = await transaction.get(ref);
        if (expectedStock != null &&
            (!current.exists || current.data()!['stock'] != expectedStock)) {
          throw ProductStockConflict();
        }
        transaction.set(ref, {
          ...product.toJson(),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      });

  @override
  Future<void> updateOrderStatus(String id, String status) =>
      _db.runTransaction((transaction) async {
        final ref = _db.collection('orders').doc(id);
        final snapshot = await transaction.get(ref);
        if (!snapshot.exists) throw StateError('Order no longer exists.');
        final data = snapshot.data()!;
        final previous = data['status'] as String;
        if (previous == status) return;
        const transitions = {
          'placed': ['confirmed', 'cancelled'],
          'confirmed': ['shipped', 'cancelled'],
          'shipped': ['delivered'],
          'delivered': <String>[],
          'cancelled': <String>[],
        };
        if (!(transitions[previous]?.contains(status) ?? false)) {
          throw StateError('Invalid status transition.');
        }
        if (status == 'cancelled') {
          final items = (data['items'] as List).cast<Map>();
          final refs = items
              .map(
                (item) =>
                    _db.collection('products').doc(item['productId'] as String),
              )
              .toList();
          final products = await Future.wait(refs.map(transaction.get));
          for (var i = 0; i < products.length; i++) {
            if (products[i].exists) {
              transaction.update(refs[i], {
                'stock':
                    (products[i].data()!['stock'] as int) +
                    (items[i]['quantity'] as int),
                'updatedAt': FieldValue.serverTimestamp(),
              });
            }
          }
        }
        transaction.update(ref, {
          'status': status,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });

  @override
  Future<String> uploadProductImage(String name, List<int> bytes) async {
    final ref = FirebaseStorage.instance.ref(
      'products/${DateTime.now().microsecondsSinceEpoch}-$name',
    );
    await ref.putData(
      Uint8List.fromList(bytes),
      SettableMetadata(contentType: 'image/jpeg'),
    );
    return ref.getDownloadURL();
  }

  @override
  void dispose() {}
}
