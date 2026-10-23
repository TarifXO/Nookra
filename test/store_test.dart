import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nookra/core/store_controller.dart';
import 'package:nookra/data/demo_repository.dart';
import 'package:nookra/data/demo_catalog.dart';
import 'package:nookra/domain/models.dart';

class RetryProbeRepository extends DemoRepository {
  RetryProbeRepository(super.prefs, {this.fail = false});
  final bool fail;
  String? receivedId;
  @override
  Future<StoreOrder> checkout({
    required List<CartLine> lines,
    required DeliveryAddress address,
    required String coupon,
    required String requestId,
  }) async {
    receivedId = requestId;
    if (fail) {
      throw StateError('Connection interrupted');
    }
    return super.checkout(
      lines: lines,
      address: address,
      coupon: coupon,
      requestId: requestId,
    );
  }
}

void main() {
  const address = DeliveryAddress(
    name: 'Test Buyer',
    phone: '01001234567',
    city: 'Cairo',
    street: '12 Garden Street',
  );
  late SharedPreferences prefs;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });
  test(
    'money uses integer minor units and shipping threshold applies after discounts',
    () {
      final product = Product.fromJson('test', {
        ...demoProducts.first.toJson(),
        'priceMinor': 150000,
      });
      expect(quoteCart([CartLine(product, 1)], '').shippingMinor, 0);
      final quote = quoteCart([CartLine(product, 1)], 'WELCOME10');
      expect(quote.discountMinor, 15000);
      expect(quote.shippingMinor, 6500);
      expect(quote.totalMinor, 141500);
    },
  );
  test('a retry returns one order and decrements stock once', () async {
    final repo = DemoRepository(prefs);
    final initial = (await repo.watchProducts().first).first;
    final first = await repo.checkout(
      lines: [CartLine(initial, 2)],
      address: address,
      coupon: '',
      requestId: 'idempotent-key',
    );
    final second = await repo.checkout(
      lines: [CartLine(initial, 2)],
      address: address,
      coupon: '',
      requestId: 'idempotent-key',
    );
    expect(second.id, first.id);
    expect((await repo.watchOrders().first).length, 1);
    expect((await repo.watchProducts().first).first.stock, initial.stock - 2);
    repo.dispose();
  });
  test(
    'rejecting unavailable stock leaves orders and catalog unchanged',
    () async {
      final repo = DemoRepository(prefs);
      final initial = (await repo.watchProducts().first).first;
      await expectLater(
        repo.checkout(
          lines: [CartLine(initial, initial.stock + 1)],
          address: address,
          coupon: '',
          requestId: 'invalid-stock',
        ),
        throwsStateError,
      );
      expect(await repo.watchOrders().first, isEmpty);
      expect((await repo.watchProducts().first).first.stock, initial.stock);
      repo.dispose();
    },
  );
  test('cart, favorites and language survive controller recreation', () async {
    final store = StoreController(DemoRepository(prefs), prefs);
    await Future<void>.delayed(Duration.zero);
    await store.add(store.products.first);
    await store.toggleFavorite(store.products.first.id);
    await store.toggleLanguage();
    store.dispose();
    final restored = StoreController(DemoRepository(prefs), prefs);
    await Future<void>.delayed(Duration.zero);
    expect(restored.cartCount, 1);
    expect(restored.favorites, contains(demoProducts.first.id));
    expect(restored.arabic, false);
    restored.dispose();
  });
  test(
    'successful checkout clears the cart and persists order history',
    () async {
      final store = StoreController(DemoRepository(prefs), prefs);
      await Future<void>.delayed(Duration.zero);
      await store.add(store.products.first);
      final order = await store.checkout(address);
      expect(store.cart, isEmpty);
      expect(store.busy, false);
      store.dispose();
      final repo = DemoRepository(prefs);
      expect((await repo.watchOrders().first).single.id, order.id);
      repo.dispose();
    },
  );
  test(
    'checkout retries keep their key across an app restart without storing address PII',
    () async {
      final firstRepo = RetryProbeRepository(prefs, fail: true);
      final first = StoreController(firstRepo, prefs);
      await Future<void>.delayed(Duration.zero);
      await first.add(first.products.first);
      await expectLater(first.checkout(address), throwsStateError);
      final id = firstRepo.receivedId;
      final pending = prefs.getString('nookra.pendingCheckout')!;
      expect(pending, isNot(contains(address.phone)));
      expect(first.cartCount, 1);
      first.dispose();
      final secondRepo = RetryProbeRepository(prefs);
      final second = StoreController(secondRepo, prefs);
      await Future<void>.delayed(Duration.zero);
      await second.checkout(address);
      expect(secondRepo.receivedId, id);
      expect(prefs.getString('nookra.pendingCheckout'), isNull);
      second.dispose();
    },
  );
}
