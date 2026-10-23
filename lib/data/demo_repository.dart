import 'dart:async';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../domain/models.dart';
import 'commerce_repository.dart';
import 'demo_catalog.dart';

class DemoRepository implements CommerceRepository {
  DemoRepository(this.prefs) {
    _products = List.of(demoProducts);
    final catalog = prefs.getString('nookra.demoProducts');
    if (catalog != null) {
      try {
        _products = (jsonDecode(catalog) as List).map((item) {
          final data = Map<String, dynamic>.from(item as Map);
          return Product.fromJson(data['id'] as String, data);
        }).toList();
      } catch (_) {
        _products = List.of(demoProducts);
      }
    }
    final raw = prefs.getString('nookra.orders');
    if (raw != null) {
      try {
        _orders = (jsonDecode(raw) as List).map((item) {
          final map = Map<String, dynamic>.from(item as Map);
          return StoreOrder.fromJson(map['id'] as String, map);
        }).toList();
      } catch (_) {
        _orders = [];
      }
    }
  }

  final SharedPreferences prefs;
  late List<Product> _products;
  List<StoreOrder> _orders = [];
  final _productsChanged = StreamController<void>.broadcast();
  final _ordersChanged = StreamController<void>.broadcast();
  final _requests = <String, StoreOrder>{};
  @override
  bool get isDemo => true;
  @override
  StoreIdentity? identity = const StoreIdentity(
    'demo-customer',
    'hello@nookra.demo',
    admin: true,
  );

  @override
  Stream<List<Product>> watchProducts() async* {
    yield List.unmodifiable(_products.where((p) => p.active));
    await for (final _ in _productsChanged.stream) {
      yield List.unmodifiable(_products.where((p) => p.active));
    }
  }

  @override
  Stream<List<Product>> watchManagedProducts() async* {
    yield List.unmodifiable(_products);
    await for (final _ in _productsChanged.stream) {
      yield List.unmodifiable(_products);
    }
  }

  Future<void> _saveCatalog() => prefs.setString(
    'nookra.demoProducts',
    jsonEncode(_products.map((p) => {'id': p.id, ...p.toJson()}).toList()),
  );

  @override
  Stream<List<StoreOrder>> watchOrders({bool merchant = false}) async* {
    yield identity == null ? [] : List.unmodifiable(_orders);
    await for (final _ in _ordersChanged.stream) {
      yield identity == null ? [] : List.unmodifiable(_orders);
    }
  }

  @override
  Future<void> signIn(String email, String password) async {
    final knownEmail = prefs.getString('nookra.demoProfileEmail');
    final known = knownEmail == email.trim();
    identity = StoreIdentity(
      'demo-customer',
      email.trim(),
      admin: !known,
      displayName: known ? prefs.getString('nookra.demoProfileName') ?? '' : '',
    );
  }

  @override
  Future<void> register(
    String email,
    String password, {
    required String displayName,
  }) async {
    final name = normalizeDisplayName(displayName);
    identity = StoreIdentity('demo-customer', email.trim(), displayName: name);
    await prefs.setString('nookra.demoProfileEmail', email.trim());
    await prefs.setString('nookra.demoProfileName', name);
  }

  @override
  Future<void> updateDisplayName(String displayName) async {
    final name = normalizeDisplayName(displayName);
    final user = identity;
    if (user == null) throw StateError('Sign in first.');
    await prefs.setString('nookra.demoProfileEmail', user.email);
    await prefs.setString('nookra.demoProfileName', name);
    identity = StoreIdentity(
      user.uid,
      user.email,
      admin: user.admin,
      displayName: name,
    );
  }

  @override
  Future<void> resetPassword(String email) async {}
  @override
  Future<void> signOut() async {
    identity = null;
  }

  @override
  Future<void> deleteAccount() async {
    identity = null;
    _orders.clear();
    _requests.clear();
    await prefs.remove('nookra.orders');
    await prefs.remove('nookra.demoProfileEmail');
    await prefs.remove('nookra.demoProfileName');
    _ordersChanged.add(null);
  }

  @override
  Future<StoreOrder> checkout({
    required List<CartLine> lines,
    required DeliveryAddress address,
    required String coupon,
    required String requestId,
  }) async {
    if (_requests.containsKey(requestId)) {
      return _requests[requestId]!;
    }
    if (identity == null) {
      throw StateError('Sign in to place an order.');
    }
    if (lines.isEmpty) {
      throw StateError('Your bag is empty.');
    }
    final repriced = lines.map((line) {
      final product = _products.firstWhere((p) => p.id == line.product.id);
      if (!product.active ||
          line.quantity < 1 ||
          line.quantity > product.stock) {
        throw StateError('A product is no longer available in this quantity.');
      }
      return CartLine(product, line.quantity);
    }).toList();
    final quote = quoteCart(repriced, coupon);
    final order = StoreOrder(
      id: 'NK-${DateTime.now().microsecondsSinceEpoch}',
      totalMinor: quote.totalMinor,
      subtotalMinor: quote.subtotalMinor,
      shippingMinor: quote.shippingMinor,
      discountMinor: quote.discountMinor,
      userId: identity!.uid,
      createdAt: DateTime.now(),
      address: address,
      items: repriced
          .map(
            (line) => {
              ...line.toJson(),
              'nameAr': line.product.nameAr,
              'nameEn': line.product.nameEn,
              'priceMinor': line.product.priceMinor,
            },
          )
          .toList(),
    );
    for (final line in repriced) {
      final index = _products.indexWhere((p) => p.id == line.product.id);
      final json = _products[index].toJson();
      json['stock'] = line.product.stock - line.quantity;
      _products[index] = Product.fromJson(line.product.id, json);
    }
    _orders.insert(0, order);
    _requests[requestId] = order;
    await _saveCatalog();
    await prefs.setString(
      'nookra.orders',
      jsonEncode(_orders.map((o) => o.toJson()).toList()),
    );
    _productsChanged.add(null);
    _ordersChanged.add(null);
    return order;
  }

  @override
  Future<void> saveProduct(Product product, {int? expectedStock}) async {
    if (identity?.admin != true) {
      throw StateError('Merchant access required.');
    }
    final index = _products.indexWhere((p) => p.id == product.id);
    if (expectedStock != null &&
        (index < 0 || _products[index].stock != expectedStock)) {
      throw ProductStockConflict();
    }
    if (index < 0) {
      _products.add(product);
    } else {
      _products[index] = product;
    }
    await _saveCatalog();
    _productsChanged.add(null);
  }

  @override
  Future<void> updateOrderStatus(String id, String status) async {
    if (identity?.admin != true) {
      throw StateError('Merchant access required.');
    }
    final index = _orders.indexWhere((o) => o.id == id);
    final order = _orders[index];
    if (order.status == status) {
      return;
    }
    const transitions = {
      'placed': ['confirmed', 'cancelled'],
      'confirmed': ['shipped', 'cancelled'],
      'shipped': ['delivered'],
      'delivered': <String>[],
      'cancelled': <String>[],
    };
    if (!(transitions[order.status]?.contains(status) ?? false)) {
      throw StateError('This status transition is not allowed.');
    }
    if (status == 'cancelled') {
      for (final item in order.items) {
        final pIndex = _products.indexWhere((p) => p.id == item['productId']);
        if (pIndex >= 0) {
          final product = _products[pIndex];
          _products[pIndex] = Product.fromJson(product.id, {
            ...product.toJson(),
            'stock': product.stock + (item['quantity'] as int),
          });
        }
      }
      await _saveCatalog();
      _productsChanged.add(null);
    }
    final json = _orders[index].toJson()..['status'] = status;
    _orders[index] = StoreOrder.fromJson(id, json);
    await prefs.setString(
      'nookra.orders',
      jsonEncode(_orders.map((o) => o.toJson()).toList()),
    );
    _ordersChanged.add(null);
  }

  @override
  Future<String> uploadProductImage(String name, List<int> bytes) async =>
      throw UnsupportedError('Image uploads require Firebase mode.');
  @override
  void dispose() {
    _productsChanged.close();
    _ordersChanged.close();
  }
}
