import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:nookra/app.dart';
import 'package:nookra/bootstrap.dart';
import 'package:nookra/core/store_controller.dart';
import 'package:nookra/ui/screens/auth_screen.dart';
import 'package:nookra/ui/screens/product_screen.dart';
import 'package:nookra/ui/screens/shop_screen.dart';
import 'package:nookra/ui/widgets/common.dart';

/// Explicit real-project test. Creates and deletes only its synthetic QA account.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Live catalog, locales, profile persistence, admin isolation and navigation',
    (tester) async {
      if (!const bool.fromEnvironment('LIVE_PROFILE_TEST')) return;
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
        expect(condition(), true, reason: 'Timed out waiting for Firebase/UI');
      }

      await until(() => find.byType(StoreShell).evaluate().isNotEmpty);
      expect(store.demo, false);
      await until(() => !store.loading);
      expect(store.catalogError, false);
      expect(store.products, isNotEmpty);
      await tester.runAsync(store.signOut);
      if (store.arabic) await store.toggleLanguage();
      await tester.pumpAndSettle();
      expect(
        Directionality.of(tester.element(find.byType(StoreShell))),
        TextDirection.ltr,
      );
      await tester.tap(find.byTooltip('Change language'));
      await tester.pumpAndSettle();
      expect(
        Directionality.of(tester.element(find.byType(StoreShell))),
        TextDirection.rtl,
      );
      await tester.tap(find.byTooltip('تغيير اللغة'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Shop').last);
      await tester.pumpAndSettle();
      final catalogScroll = find
          .descendant(
            of: find.byType(ShopScreen),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.fling(catalogScroll, const Offset(0, -250), 700);
      await tester.pumpAndSettle();
      final card = find.byType(ProductCard).first;
      await tester.ensureVisible(card);
      await tester.tap(card);
      await tester.pumpAndSettle();
      expect(find.byType(ProductScreen), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(ShopScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
      debugPrint(
        'NOOKRA_PROFILE_STEP: live catalog, RTL/LTR, scroll and product navigation passed',
      );
      store.navigate(4);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('New here? Create an account'));
      await tester.pumpAndSettle();
      const email = String.fromEnvironment('TEST_EMAIL'),
          password = String.fromEnvironment('TEST_PASSWORD');
      expect(email, isNotEmpty);
      expect(password.length, greaterThanOrEqualTo(8));
      var created = false;
      addTearDown(() async {
        if (created || store.identity?.email == email) {
          await tester.runAsync(() async {
            await store.authenticate(email, password);
            await store.deleteAccount();
          });
        }
      });
      await tester.enterText(
        find.byKey(const ValueKey('signup-name')),
        '  Mariam   QA  ',
      );
      await tester.enterText(find.byKey(const ValueKey('auth-email')), email);
      await tester.enterText(
        find.byKey(const ValueKey('auth-password')),
        password,
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      final submit = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Create account'),
      );
      submit.onPressed!();
      await until(
        () =>
            store.identity?.displayName == 'Mariam QA' &&
            find.byType(AuthScreen).evaluate().isEmpty,
      );
      created = true;
      await tester.pumpAndSettle();
      expect(find.text('Mariam QA'), findsOneWidget);
      expect(find.text(email), findsOneWidget);
      debugPrint('NOOKRA_PROFILE_STEP: signup name visible in profile');
      await tester.tap(find.text('Edit name'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'Mariam Updated QA');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Save'))
          .onPressed!();
      await until(() => find.byType(AlertDialog).evaluate().isEmpty);
      await tester.pumpAndSettle();
      expect(find.text('Mariam Updated QA'), findsOneWidget);
      await tester.runAsync(store.signOut);
      await tester.runAsync(() => store.authenticate(email, password));
      await tester.pumpAndSettle();
      expect(store.identity?.displayName, 'Mariam Updated QA');
      expect(find.text('Mariam Updated QA'), findsOneWidget);
      debugPrint(
        'NOOKRA_PROFILE_STEP: saved name restored from Firebase after sign-in',
      );
      await tester.ensureVisible(find.text('Admin sign-in'));
      await tester.tap(find.text('Admin sign-in'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('signup-name')), findsNothing);
      expect(find.text('New here? Create an account'), findsNothing);
      await tester.enterText(find.byKey(const ValueKey('auth-email')), email);
      await tester.enterText(
        find.byKey(const ValueKey('auth-password')),
        password,
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Sign in'))
          .onPressed!();
      await until(
        () => find
            .text(
              'This customer account has no admin access. Use your authorized admin account.',
            )
            .evaluate()
            .isNotEmpty,
      );
      expect(store.identity, isNull);
      expect(store.isMerchant, false);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.runAsync(() => store.authenticate(email, password));
      await tester.pumpAndSettle();
      for (final tab in [1, 2, 3, 4, 0]) {
        store.navigate(tab);
        await tester.pumpAndSettle();
        await binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(store.tab, 0);
        expect(find.byType(StoreShell), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
      await tester.runAsync(store.deleteAccount);
      created = false;
      expect(store.identity, isNull);
      await tester.pumpAndSettle();
      debugPrint(
        'NOOKRA_PROFILE_RESULT: ${jsonEncode({
          'firebaseNameSaved': true,
          'liveCatalogLoaded': true,
          'arabicAndEnglishLayouts': true,
          'scrollAndProductNavigation': true,
          'customerAdminAccessRejected': true,
          'editPersistedAfterSignIn': true,
          'backTabs': [1, 2, 3, 4],
          'homeBackStaysOpen': true,
          'testAccountDeleted': true,
        })}',
      );
    },
    timeout: const Timeout(Duration(minutes: 6)),
  );
}
