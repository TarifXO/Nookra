import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nookra/app.dart';
import 'package:nookra/admin_app.dart';
import 'package:nookra/core/store_controller.dart';
import 'package:nookra/data/commerce_repository.dart';
import 'package:nookra/data/demo_repository.dart';
import 'package:nookra/ui/screens/auth_screen.dart';

class CustomerRepository extends DemoRepository {
  CustomerRepository(super.prefs) {
    identity = null;
  }
  @override
  Future<void> signIn(String email, String password) async {
    identity = StoreIdentity('customer', email);
  }
}

void main() {
  Future<StoreController> create({bool arabic = false}) async {
    SharedPreferences.setMockInitialValues({'nookra.arabic': arabic});
    final prefs = await SharedPreferences.getInstance();
    return StoreController(CustomerRepository(prefs), prefs);
  }

  testWidgets(
    'profile shows selected language, switches explicitly, and persists it',
    (tester) async {
      final state = await create();
      state.navigate(4);
      await tester.pumpWidget(NookraApp(store: state));
      await tester.pumpAndSettle();
      expect(find.text('Language'), findsOneWidget);
      expect(find.text('English'), findsOneWidget);
      expect(find.text('العربية'), findsNothing);
      await tester.tap(find.text('Language'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('العربية'));
      await tester.pumpAndSettle();
      expect(find.text('اللغة'), findsOneWidget);
      expect(find.text('العربية'), findsOneWidget);
      expect(find.text('English'), findsNothing);
      expect(state.prefs.getBool('nookra.arabic'), true);
      await tester.tap(find.text('اللغة'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();
      expect(find.text('Language'), findsOneWidget);
      expect(find.text('English'), findsOneWidget);
      expect(state.prefs.getBool('nookra.arabic'), false);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      state.dispose();
    },
  );
  testWidgets(
    'admin sign-in has no public registration and rejects customer accounts',
    (tester) async {
      final state = await create();
      await tester.pumpWidget(
        MaterialApp(home: AuthScreen(store: state, admin: true)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Admin sign-in'), findsOneWidget);
      expect(find.text('New here? Create an account'), findsNothing);
      await tester.enterText(
        find.byType(TextFormField).at(0),
        'buyer@example.com',
      );
      await tester.enterText(find.byType(TextFormField).at(1), 'password123');
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();
      expect(find.textContaining('no admin access'), findsOneWidget);
      expect(state.identity, isNull);
      expect(state.isMerchant, false);
      await tester.pumpWidget(const SizedBox());
      state.dispose();
    },
  );
  testWidgets('Studio opens the dedicated admin login', (tester) async {
    final state = await create();
    await tester.pumpWidget(NookraAdminApp(store: state));
    await tester.pumpAndSettle();
    expect(find.text('Admin sign-in'), findsOneWidget);
    expect(find.text('New here? Create an account'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    state.dispose();
  });
  test('admin registration is rejected before calling the backend', () async {
    final state = await create();
    await expectLater(
      state.authenticate(
        'buyer@example.com',
        'password123',
        register: true,
        admin: true,
      ),
      throwsA(isA<AdminAccessDenied>()),
    );
    expect(state.identity, isNull);
    state.dispose();
  });
}
