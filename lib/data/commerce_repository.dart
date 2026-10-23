import '../domain/models.dart';

class AdminAccessDenied implements Exception {}

class ProductStockConflict implements Exception {}

String normalizeDisplayName(String value) {
  final name = value.trim().replaceAll(RegExp(r'\s+'), ' ');
  if (name.length < 2 ||
      name.length > 80 ||
      RegExp(r'[\x00-\x1F\x7F]').hasMatch(name)) {
    throw ArgumentError('Enter a name between 2 and 80 characters.');
  }
  return name;
}

class StoreIdentity {
  const StoreIdentity(
    this.uid,
    this.email, {
    this.admin = false,
    this.displayName = '',
  });
  final String uid, email, displayName;
  final bool admin;
}

abstract class CommerceRepository {
  bool get isDemo;
  StoreIdentity? get identity;
  Stream<List<Product>> watchProducts();
  Stream<List<Product>> watchManagedProducts();
  Stream<List<StoreOrder>> watchOrders({bool merchant = false});
  Future<void> signIn(String email, String password);
  Future<void> register(
    String email,
    String password, {
    required String displayName,
  });
  Future<void> updateDisplayName(String displayName);
  Future<void> resetPassword(String email);
  Future<void> signOut();
  Future<void> deleteAccount();
  Future<StoreOrder> checkout({
    required List<CartLine> lines,
    required DeliveryAddress address,
    required String coupon,
    required String requestId,
  });
  Future<void> saveProduct(Product product, {int? expectedStock});
  Future<void> updateOrderStatus(String id, String status);
  Future<String> uploadProductImage(String name, List<int> bytes);
  void dispose();
}
