import 'dart:convert';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:nookra/app.dart';
import 'package:nookra/bootstrap.dart';
import 'package:nookra/core/store_controller.dart';
import 'package:nookra/data/firebase_repository.dart';
import 'package:nookra/ui/screens/auth_screen.dart';
import 'package:nookra/ui/screens/bag_screen.dart';
import 'package:nookra/ui/screens/shop_screen.dart';

/// Opt-in only. Creates a synthetic account/order in the configured real project,
/// cancels the order to restore stock, then removes the synthetic account and PII.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'live registration, checkout, admin sync, cancellation and native performance',
    (tester) async {
      if (!const bool.fromEnvironment('LIVE_TEST')) return;
      binding.testTextInput.register();
      addTearDown(binding.testTextInput.unregister);
      late StoreController store;
      await bootstrap((controller) {
        store = controller;
        return NookraApp(store: controller);
      });
      Future<void> until(bool Function() condition) async {
        final deadline = DateTime.now().add(const Duration(seconds: 45));
        while (!condition() && DateTime.now().isBefore(deadline)) {
          await tester.pump(const Duration(milliseconds: 200));
        }
        expect(
          condition(),
          true,
          reason: 'Timed out waiting for live Firebase/UI state',
        );
      }

      await until(() => !store.loading);
      expect(store.demo, false);
      expect(store.catalogError, false);
      await tester.runAsync(store.signOut);
      if (store.arabic) await store.toggleLanguage();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Account').last);
      await tester.pumpAndSettle();
      expect(find.text('English'), findsOneWidget);
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('New here? Create an account'));
      await tester.pumpAndSettle();
      const email = String.fromEnvironment('TEST_EMAIL');
      const password = String.fromEnvironment('TEST_PASSWORD');
      await tester.enterText(
        find.byKey(const ValueKey('signup-name')),
        'Nookra QA',
      );
      await tester.enterText(find.byKey(const ValueKey('auth-email')), email);
      await tester.enterText(
        find.byKey(const ValueKey('auth-password')),
        password,
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      debugPrint('NOOKRA_STEP: submitting customer registration');
      await tester.ensureVisible(find.text('Create account'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create account'));
      await until(
        () =>
            store.identity?.email == email &&
            find.byType(AuthScreen).evaluate().isEmpty,
      );
      debugPrint('NOOKRA_STEP: real customer registered');
      expect(store.isMerchant, false);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Shop').last);
      await tester.pumpAndSettle();
      final selected = store.products.firstWhere((p) => p.stock > 0);
      final stockBefore = selected.stock;
      // Select a real catalog piece through the customer UI.
      final button = find.byTooltip('Add to bag').first;
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(store.cartCount, 1);
      final actual = store.cart.single.product;
      final actualStock = actual.stock;
      await tester.tap(find.text('My bag').last);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Continue to checkout'));
      await tester.tap(find.text('Continue to checkout'));
      await tester.pumpAndSettle();
      expect(find.byType(CheckoutScreen), findsOneWidget);
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Nookra QA — do not fulfill');
      await tester.enterText(fields.at(1), '01000000000');
      await tester.enterText(fields.at(2), 'TEST — Cairo');
      await tester.enterText(fields.at(3), 'TEST ONLY — do not ship');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      debugPrint('NOOKRA_STEP: submitting real test order');
      await tester.ensureVisible(find.text('Place my order'));
      await tester.pumpAndSettle();
      final submit = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Place my order'),
      );
      expect(submit.onPressed, isNotNull);
      submit.onPressed!();
      await until(() => find.byType(OrderSuccess).evaluate().isNotEmpty);
      await tester.pumpAndSettle();
      await until(() => store.orders.isNotEmpty);
      final order = store.orders.first;
      debugPrint('NOOKRA_STEP: live order received');
      expect(
        order.totalMinor,
        actual.priceMinor + (actual.priceMinor >= 150000 ? 0 : 6500),
      );
      await until(
        () =>
            store.products.firstWhere((p) => p.id == actual.id).stock ==
            actualStock - 1,
      );
      await tester.tap(find.text('Track my order'));
      await tester.pumpAndSettle();
      // Independent admin connection sees the customer order in the same live DB.
      await tester.runAsync(store.signOut);
      await tester.runAsync(
        () => store.authenticate(
          const String.fromEnvironment('ADMIN_EMAIL'),
          const String.fromEnvironment('ADMIN_PASSWORD'),
          admin: true,
        ),
      );
      await until(
        () =>
            store.isMerchant &&
            store.merchantOrders.any((o) => o.id == order.id),
      );
      debugPrint('NOOKRA_STEP: admin received customer order');
      final admin = store.repository as FirebaseRepository;
      await tester.runAsync(
        () => admin.updateOrderStatus(order.id, 'confirmed'),
      );
      await until(
        () => store.merchantOrders.any(
          (o) => o.id == order.id && o.status == 'confirmed',
        ),
      );
      await tester.runAsync(
        () => admin.updateOrderStatus(order.id, 'cancelled'),
      );
      await tester.runAsync(
        () => admin.updateOrderStatus(order.id, 'cancelled'),
      );
      await until(
        () =>
            store.products.firstWhere((p) => p.id == actual.id).stock ==
            actualStock,
      );
      await tester.runAsync(store.signOut);
      await tester.runAsync(() => store.authenticate(email, password));
      await until(
        () => store.orders.any(
          (o) => o.id == order.id && o.status == 'cancelled',
        ),
      );
      final timings = <FrameTiming>[];
      void record(List<FrameTiming> frames) => timings.addAll(frames);
      SchedulerBinding.instance.addTimingsCallback(record);
      for (var i = 0; i < 4; i++) {
        await tester.tap(find.text('Shop').last);
        await tester.pumpAndSettle();
        final scroll = find
            .descendant(
              of: find.byType(ShopScreen),
              matching: find.byType(Scrollable),
            )
            .first;
        await tester.fling(scroll, const Offset(0, -420), 900);
        await tester.pumpAndSettle();
        await tester.fling(scroll, const Offset(0, 420), 900);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Account').last);
        await tester.pumpAndSettle();
      }
      SchedulerBinding.instance.removeTimingsCallback(record);
      double p95(Iterable<Duration> values) {
        final sorted = values.map((d) => d.inMicroseconds / 1000).toList()
          ..sort();
        return sorted.isEmpty ? 0 : sorted[((sorted.length - 1) * .95).round()];
      }

      final metrics = {
        'frames': timings.length,
        'p95BuildMs': p95(timings.map((f) => f.buildDuration)),
        'p95RasterMs': p95(timings.map((f) => f.rasterDuration)),
        'orderId': order.id,
        'stockRestored': true,
        'customerSawAdminUpdate': true,
        'catalogCount': store.products.length,
        'stockBeforeProbe': stockBefore,
      };
      expect(tester.takeException(), isNull);
      await tester.runAsync(store.deleteAccount);
      expect(store.identity, isNull);
      await tester.pumpAndSettle();
      // The normal customer screen remains open with no privileged account signed in.
      store.navigate(0);
      await tester.pumpAndSettle();
      debugPrint('NOOKRA_LIVE_RESULT: ${jsonEncode(metrics)}');
    },
    timeout: const Timeout(Duration(minutes: 6)),
  );
}
