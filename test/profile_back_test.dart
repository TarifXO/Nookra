import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nookra/app.dart';
import 'package:nookra/core/store_controller.dart';
import 'package:nookra/data/commerce_repository.dart';
import 'package:nookra/data/demo_repository.dart';
import 'package:nookra/ui/screens/auth_screen.dart';

void main() {
  Future<StoreController> guest() async {
    SharedPreferences.setMockInitialValues({'nookra.arabic': false});
    final prefs = await SharedPreferences.getInstance();
    final repo = DemoRepository(prefs)..identity = null;
    return StoreController(repo, prefs);
  }

  test(
    'display names normalize spacing and validate before account creation',
    () {
      expect(normalizeDisplayName('  مريم   أحمد  '), 'مريم أحمد');
      for (final value in ['', ' ', 'A', 'a' * 81, 'Al\u0000ice']) {
        expect(() => normalizeDisplayName(value), throwsArgumentError);
      }
    },
  );
  testWidgets('signup requires a name and profile shows it with the email', (
    tester,
  ) async {
    final store = await guest();
    store.navigate(4);
    await tester.pumpWidget(NookraApp(store: store));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New here? Create an account'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('signup-name')), findsOneWidget);
    await tester.ensureVisible(find.text('Create account'));
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();
    expect(
      find.text('Enter a name between 2 and 80 characters'),
      findsOneWidget,
    );
    await tester.enterText(
      find.byKey(const ValueKey('signup-name')),
      '  Hana   Ali  ',
    );
    await tester.enterText(
      find.byKey(const ValueKey('auth-email')),
      'hana@example.com',
    );
    await tester.enterText(
      find.byKey(const ValueKey('auth-password')),
      'password123',
    );
    await tester.ensureVisible(find.text('Create account'));
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();
    expect(store.identity!.displayName, 'Hana Ali');
    expect(store.isMerchant, false);
    expect(find.text('Hana Ali'), findsOneWidget);
    expect(find.text('hana@example.com'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    store.dispose();
  });
  testWidgets(
    'existing users can edit their profile name and it survives sign-in',
    (tester) async {
      final store = await guest();
      await store.authenticate(
        'hana@example.com',
        'password123',
        register: true,
        displayName: 'Hana Ali',
      );
      store.navigate(4);
      await tester.pumpWidget(NookraApp(store: store));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit name'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'مريم أحمد');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('مريم أحمد'), findsOneWidget);
      await store.signOut();
      await store.authenticate('hana@example.com', 'password123');
      await tester.pumpAndSettle();
      expect(store.identity!.displayName, 'مريم أحمد');
      expect(find.text('مريم أحمد'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      store.dispose();
    },
  );
  testWidgets('Back on every main tab returns Home and Home stays open', (
    tester,
  ) async {
    final store = await guest();
    await tester.pumpWidget(NookraApp(store: store));
    await tester.pumpAndSettle();
    for (final tab in [1, 2, 3, 4, 0]) {
      store.navigate(tab);
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(store.tab, 0);
      expect(find.byType(StoreShell), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    store.dispose();
  });
  testWidgets('Back from a pushed page returns to its main tab first', (
    tester,
  ) async {
    final store = await guest();
    store.navigate(4);
    await tester.pumpWidget(NookraApp(store: store));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.byType(AuthScreen), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(AuthScreen), findsNothing);
    expect(store.tab, 4);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(store.tab, 0);
    await tester.pumpWidget(const SizedBox());
    store.dispose();
  });
}
