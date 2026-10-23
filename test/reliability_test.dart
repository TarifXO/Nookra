import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nookra/app.dart';
import 'package:nookra/core/store_controller.dart';
import 'package:nookra/data/commerce_repository.dart';
import 'package:nookra/data/demo_repository.dart';
import 'package:nookra/data/demo_catalog.dart';
import 'package:nookra/domain/models.dart';
import 'package:nookra/ui/widgets/common.dart';

class LargeCatalog extends DemoRepository {
  LargeCatalog(super.prefs);
  @override
  Stream<List<Product>> watchProducts() => Stream.value(
    List.generate(
      200,
      (i) => Product.fromJson('catalog-$i', demoProducts.first.toJson()),
    ),
  );
}

void main() {
  test(
    'stale admin save preserves stock changed by another operation',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = DemoRepository(prefs);
      final original = (await repo.watchProducts().first).first;
      final changed = Product.fromJson(original.id, {
        ...original.toJson(),
        'stock': original.stock - 1,
      });
      await repo.saveProduct(changed, expectedStock: original.stock);
      await expectLater(
        repo.saveProduct(original, expectedStock: original.stock),
        throwsA(isA<ProductStockConflict>()),
      );
      expect(
        (await repo.watchProducts().first).first.stock,
        original.stock - 1,
      );
      repo.dispose();
    },
  );
  testWidgets('large catalog builds visible cards instead of every product', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'nookra.arabic': false});
    final prefs = await SharedPreferences.getInstance();
    final store = StoreController(LargeCatalog(prefs), prefs)..navigate(1);
    await tester.pumpWidget(NookraApp(store: store));
    await tester.pumpAndSettle();
    expect(store.products.length, 200);
    expect(find.byType(ProductCard).evaluate().length, lessThan(15));
    await tester.fling(
      find.byType(CustomScrollView).first,
      const Offset(0, -900),
      1000,
    );
    await tester.pumpAndSettle();
    expect(find.byType(ProductCard).evaluate().length, lessThan(15));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    store.dispose();
  });
}
