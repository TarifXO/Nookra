import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:nookra/app.dart';
import 'package:nookra/bootstrap.dart';
import 'package:nookra/core/store_controller.dart';
import 'package:nookra/ui/screens/auth_screen.dart';

/// Explicit real-project test. Creates and deletes only its synthetic QA account.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Firebase profile name persists and Back returns main tabs Home',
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
      await tester.runAsync(store.signOut);
      if (store.arabic) await store.toggleLanguage();
      store.navigate(4);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('New here? Create an account'));
      await tester.pumpAndSettle();
      const email = String.fromEnvironment('TEST_EMAIL'),
          password = String.fromEnvironment('TEST_PASSWORD');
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
      expect(store.identity, isNull);
      await tester.pumpAndSettle();
      debugPrint(
        'NOOKRA_PROFILE_RESULT: ${jsonEncode({
          'firebaseNameSaved': true,
          'editPersistedAfterSignIn': true,
          'backTabs': [1, 2, 3, 4],
          'homeBackStaysOpen': true,
          'testAccountDeleted': true,
        })}',
      );
    },
    timeout: const Timeout(Duration(minutes: 4)),
  );
}
