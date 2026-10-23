import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nookra/app.dart';
import 'package:nookra/admin_app.dart';
import 'package:nookra/core/store_controller.dart';
import 'package:nookra/data/demo_repository.dart';
import 'package:nookra/ui/screens/bag_screen.dart';
import 'package:nookra/ui/screens/auth_screen.dart';

Future<void> loadFonts() async {
  final icons = FontLoader('MaterialIcons')
    ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
  await icons.load();
  for (final name in ['Cairo', 'DMSans']) {
    final loader = FontLoader(name)
      ..addFont(rootBundle.load('assets/fonts/$name.ttf'));
    await loader.load();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);
  Future<StoreController> store({bool english = false}) async {
    SharedPreferences.setMockInitialValues({'nookra.arabic': !english});
    final prefs = await SharedPreferences.getInstance();
    return StoreController(DemoRepository(prefs), prefs);
  }

  void size(WidgetTester tester, Size value) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = value;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<void> capture(WidgetTester tester, GlobalKey key, String name) async {
    if (!const bool.fromEnvironment('CAPTURE_SCREENSHOTS')) {
      return;
    }
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 2);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    await Directory('docs/screenshots').create(recursive: true);
    await File(
      'docs/screenshots/$name.png',
    ).writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  }

  testWidgets(
    'Arabic storefront is RTL and switches language without losing the bag',
    (tester) async {
      size(tester, const Size(390, 844));
      final state = await store();
      await tester.pumpWidget(NookraApp(store: state));
      await tester.pumpAndSettle();
      expect(find.text('تفاصيل صغيرة،\nحياة أجمل.'), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.byType(StoreShell))),
        TextDirection.rtl,
      );
      await state.add(state.products.first);
      await tester.tap(find.byTooltip('تغيير اللغة'));
      await tester.pumpAndSettle();
      expect(find.text('Small details.\nBeautiful living.'), findsOneWidget);
      expect(state.cartCount, 1);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      state.dispose();
    },
  );
  testWidgets('customer can place an order through the address form', (
    tester,
  ) async {
    size(tester, const Size(430, 932));
    final state = await store(english: true);
    await tester.pumpWidget(NookraApp(store: state));
    await tester.pumpAndSettle();
    await state.add(state.products.first);
    state.navigate(3);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Continue to checkout'));
    await tester.tap(find.text('Continue to checkout'));
    await tester.pumpAndSettle();
    expect(find.byType(CheckoutScreen), findsOneWidget);
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Test Buyer');
    await tester.enterText(fields.at(1), '01001234567');
    await tester.enterText(fields.at(2), 'Cairo');
    await tester.enterText(fields.at(3), '12 Garden Street');
    await tester.ensureVisible(find.text('Place my order'));
    await tester.tap(find.text('Place my order'));
    await tester.pumpAndSettle();
    expect(find.byType(OrderSuccess), findsOneWidget);
    expect(state.cartCount, 0);
    expect(state.orders.length, 1);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    state.dispose();
  });
  testWidgets('sign-in validates before accepting credentials', (tester) async {
    size(tester, const Size(390, 844));
    final state = await store(english: true);
    await tester.pumpWidget(MaterialApp(home: AuthScreen(store: state)));
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid email address'), findsOneWidget);
    expect(find.text('Use at least 8 characters'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    state.dispose();
  });
  testWidgets('merchant dashboard renders and product publication works', (
    tester,
  ) async {
    size(tester, const Size(1440, 1000));
    final state = await store(english: true);
    final key = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: NookraAdminApp(store: state),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('A good day starts here.'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.runAsync(() => capture(tester, key, 'admin-overview'));
    await tester.tap(find.text('Products & inventory').first);
    await tester.pumpAndSettle();
    expect(find.byType(DataTable), findsOneWidget);
    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    expect(state.products.length, 7);
    expect(state.managedProducts.length, 8);
    expect(tester.takeException(), isNull);
    await tester.runAsync(() => capture(tester, key, 'admin-inventory'));
    await tester.pumpWidget(const SizedBox());
    state.dispose();
  });
  for (final width in [360.0, 390.0, 1440.0]) {
    testWidgets('storefront renders at $width without overflow', (
      tester,
    ) async {
      size(tester, Size(width, width > 1000 ? 1000 : 844));
      // Fonts are loaded once for all UI tests.
      final state = await store(english: width > 1000);
      final key = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: NookraApp(store: state),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.runAsync(
        () => capture(tester, key, 'discover-${width.toInt()}'),
      );
      state.navigate(1);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.runAsync(
        () => capture(tester, key, 'shop-${width.toInt()}'),
      );
      if (width == 390) {
        await state.add(state.products.first);
        state.navigate(3);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.runAsync(() => capture(tester, key, 'bag-390'));
      }
      await tester.pumpWidget(const SizedBox());
      state.dispose();
    });
  }
}
