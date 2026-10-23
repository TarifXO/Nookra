import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/commerce_repository.dart';
import '../domain/models.dart';

class StoreController extends ChangeNotifier {
  StoreController(this.repository, this.prefs) {
    arabic = prefs.getBool('nookra.arabic') ?? true;
    dark = prefs.getBool('nookra.dark') ?? false;
    favorites.addAll(prefs.getStringList('nookra.saved') ?? []);
    final raw = prefs.getString('nookra.cart');
    if (raw != null) {
      try {
        final map = jsonDecode(raw) as Map<String, dynamic>;
        for (final entry in map.entries) {
          if (entry.value is int && (entry.value as int) > 0) {
            _cart[entry.key] = entry.value as int;
          }
        }
      } catch (_) {
        _cart.clear();
      }
    }
    _productsSub = repository.watchProducts().listen(
      (items) {
        products = items;
        loading = false;
        catalogError = false;
        notifyListeners();
      },
      onError: (Object error) {
        loading = false;
        catalogError = true;
        notifyListeners();
      },
    );
    refreshOrders();
  }
  final CommerceRepository repository;
  final SharedPreferences prefs;
  late StreamSubscription<List<Product>> _productsSub;
  StreamSubscription<List<StoreOrder>>? _ordersSub, _merchantSub;
  StreamSubscription<List<Product>>? _inventorySub;
  bool arabic = true, dark = false, loading = true, catalogError = false;
  bool ordersError = false, busy = false;
  int tab = 0;
  String category = 'all', search = '', sort = 'curated', coupon = '';
  int maxPriceMinor = 2000000;
  List<Product> products = [];
  List<Product> managedProducts = [];
  List<StoreOrder> orders = [], merchantOrders = [];
  final favorites = <String>{};
  final _cart = <String, int>{};
  String? _checkoutRequestId;
  StoreIdentity? get identity => repository.identity;
  bool get isMerchant => identity?.admin == true;
  bool get demo => repository.isDemo;
  Locale get locale => Locale(arabic ? 'ar' : 'en');
  List<CartLine> get cart {
    final catalog = {for (final product in products) product.id: product};
    return [
      for (final entry in _cart.entries)
        if (catalog[entry.key] case final product?)
          CartLine(product, entry.value),
    ];
  }

  int get cartCount => _cart.values.fold(0, (sum, quantity) => sum + quantity);
  CheckoutQuote get quote => quoteCart(cart, coupon);
  List<Product> get filtered {
    final query = search.trim().toLowerCase();
    final result = products
        .where(
          (p) =>
              p.active &&
              (category == 'all' || p.category == category) &&
              p.priceMinor <= maxPriceMinor &&
              (query.isEmpty ||
                  ('${p.nameAr} ${p.nameEn} ${p.category}')
                      .toLowerCase()
                      .contains(query)),
        )
        .toList();
    if (sort == 'low') {
      result.sort((a, b) => a.priceMinor.compareTo(b.priceMinor));
    }
    if (sort == 'high') {
      result.sort((a, b) => b.priceMinor.compareTo(a.priceMinor));
    }
    return result;
  }

  void navigate(int index, {String? toCategory}) {
    tab = index;
    if (toCategory != null) {
      category = toCategory;
      search = '';
    }
    notifyListeners();
  }

  void setSearch(String value) {
    search = value;
    notifyListeners();
  }

  void setCategory(String value) {
    category = value;
    notifyListeners();
  }

  void setSort(String value) {
    sort = value;
    notifyListeners();
  }

  void setMaxPrice(int value) {
    maxPriceMinor = value;
    notifyListeners();
  }

  void resetFilters() {
    category = 'all';
    search = '';
    sort = 'curated';
    maxPriceMinor = 2000000;
    notifyListeners();
  }

  Future<void> toggleLanguage() async {
    arabic = !arabic;
    notifyListeners();
    await prefs.setBool('nookra.arabic', arabic);
  }

  Future<void> toggleDark() async {
    dark = !dark;
    notifyListeners();
    await prefs.setBool('nookra.dark', dark);
  }

  Future<void> toggleFavorite(String id) async {
    if (!favorites.remove(id)) {
      favorites.add(id);
    }
    await prefs.setStringList('nookra.saved', favorites.toList());
    notifyListeners();
  }

  Future<bool> add(Product product) async {
    if (busy) {
      return false;
    }
    final quantity = _cart[product.id] ?? 0;
    if (quantity >= product.stock || quantity >= 20 || !product.active) {
      return false;
    }
    _cart[product.id] = quantity + 1;
    _checkoutRequestId = null;
    await _persistCart();
    notifyListeners();
    return true;
  }

  Future<void> changeQuantity(String id, int delta) async {
    if (busy) {
      return;
    }
    final product = products.firstWhere((p) => p.id == id);
    final quantity = (_cart[id] ?? 0) + delta;
    if (quantity > product.stock || quantity > 20) {
      return;
    }
    if (quantity <= 0) {
      _cart.remove(id);
    } else {
      _cart[id] = quantity;
    }
    _checkoutRequestId = null;
    await _persistCart();
    notifyListeners();
  }

  Future<void> _persistCart() =>
      prefs.setString('nookra.cart', jsonEncode(_cart));
  void setCoupon(String code) {
    coupon = code;
    _checkoutRequestId = null;
    notifyListeners();
  }

  int _sessionGeneration = 0;
  bool _disposed = false;

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  void refreshOrders() {
    final generation = ++_sessionGeneration;
    _ordersSub?.cancel();
    _merchantSub?.cancel();
    _inventorySub?.cancel();
    managedProducts = [];
    orders = [];
    merchantOrders = [];
    ordersError = false;
    _ordersSub = repository.watchOrders().listen(
      (value) {
        if (generation != _sessionGeneration) return;
        orders = value;
        ordersError = false;
        notifyListeners();
      },
      onError: (Object error) {
        ordersError = true;
        notifyListeners();
      },
    );
    if (isMerchant) {
      _inventorySub = repository.watchManagedProducts().listen(
        (value) {
          if (generation != _sessionGeneration) return;
          managedProducts = value;
          notifyListeners();
        },
        onError: (Object error) {
          catalogError = true;
          notifyListeners();
        },
      );
      _merchantSub = repository
          .watchOrders(merchant: true)
          .listen(
            (value) {
              if (generation != _sessionGeneration) return;
              merchantOrders = value;
              notifyListeners();
            },
            onError: (Object error) {
              ordersError = true;
              notifyListeners();
            },
          );
    }
    notifyListeners();
  }

  Future<void> authenticate(
    String email,
    String password, {
    bool register = false,
    bool admin = false,
    String displayName = '',
  }) async {
    if (admin && register) throw AdminAccessDenied();
    if (register) {
      await repository.register(
        email,
        password,
        displayName: normalizeDisplayName(displayName),
      );
    } else {
      await repository.signIn(email, password);
    }
    if (admin && !isMerchant) {
      await repository.signOut();
      refreshOrders();
      throw AdminAccessDenied();
    }
    refreshOrders();
  }

  Future<void> updateDisplayName(String value) async {
    await repository.updateDisplayName(normalizeDisplayName(value));
    notifyListeners();
  }

  Future<void> signOut() async {
    await repository.signOut();
    _cart.clear();
    _checkoutRequestId = null;
    await prefs.remove('nookra.pendingCheckout');
    await _persistCart();
    refreshOrders();
  }

  Future<void> deleteAccount() async {
    await repository.deleteAccount();
    _cart.clear();
    favorites.clear();
    await prefs.remove('nookra.pendingCheckout');
    await _persistCart();
    await prefs.remove('nookra.saved');
    refreshOrders();
  }

  Future<StoreOrder> checkout(DeliveryAddress address) async {
    if (busy) {
      throw StateError('An order is already being submitted.');
    }
    busy = true;
    notifyListeners();
    try {
      final items = cart.map((line) => line.toJson()).toList()
        ..sort(
          (a, b) =>
              (a['productId'] as String).compareTo(b['productId'] as String),
        );
      final fingerprint = sha256
          .convert(
            utf8.encode(
              jsonEncode({
                'uid': identity?.uid,
                'items': items,
                'address': address.toJson(),
                'coupon': coupon,
              }),
            ),
          )
          .toString();
      final pending = prefs.getString('nookra.pendingCheckout');
      if (pending != null) {
        try {
          final previous = jsonDecode(pending) as Map<String, dynamic>;
          _checkoutRequestId = previous['fingerprint'] == fingerprint
              ? previous['id'] as String?
              : null;
        } catch (_) {
          _checkoutRequestId = null;
        }
      }
      _checkoutRequestId ??= List.generate(
        24,
        (_) => Random.secure().nextInt(16).toRadixString(16),
      ).join();
      await prefs.setString(
        'nookra.pendingCheckout',
        jsonEncode({'id': _checkoutRequestId, 'fingerprint': fingerprint}),
      );
      // Retry keys survive restarts. Only a matching bag, address and account reuse a key.
      final order = await repository.checkout(
        lines: cart,
        address: address,
        coupon: coupon,
        requestId: _checkoutRequestId!,
      );
      _cart.clear();
      coupon = '';
      _checkoutRequestId = null;
      await _persistCart();
      await prefs.remove('nookra.pendingCheckout');
      return order;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _sessionGeneration++;
    _productsSub.cancel();
    _ordersSub?.cancel();
    _merchantSub?.cancel();
    _inventorySub?.cancel();
    repository.dispose();
    super.dispose();
  }
}
