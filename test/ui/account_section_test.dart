import 'package:allergy_scanner/domain/repositories/repositories.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fakes.dart';
import 'localization_test.dart' show openApp;

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> showAccount(WidgetTester tester, AuthRepository auth) async {
    final app = await openApp(tester, 'en', auth: auth);
    app.router.go('/profile');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('account-card')));
    await tester.pumpAndSettle();
  }

  testWidgets('a signed-in account shows its email, sign-in and start date', (
    tester,
  ) async {
    final auth = _SignedInAuth();
    await showAccount(tester, auth);

    expect(find.text('Account'), findsOneWidget);
    expect(find.text('ola@example.com'), findsWidgets);
    expect(find.text('Email and password, Google'), findsOneWidget);
    expect(find.text('Mar 4, 2026'), findsOneWidget);
    expect(find.text('Sign out'), findsOneWidget);
    expect(find.text('Create an account with email'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('change-password')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('send-password-reset')));
    await tester.pumpAndSettle();
    expect(auth.resets, 1);
    expect(
      find.text('Check ola@example.com for a link to set a new password.'),
      findsOneWidget,
    );
  });

  testWidgets('a guest sees why to create an account', (tester) async {
    await showAccount(tester, FakeAuthRepository());

    expect(find.text('Guest'), findsOneWidget);
    expect(find.byKey(const ValueKey('change-password')), findsNothing);
    expect(find.text('Sign out'), findsNothing);
  });
}

class _SignedInAuth extends FakeAuthRepository {
  int resets = 0;

  @override
  bool get isAnonymous => false;

  @override
  AccountDetails get account => AccountDetails(
    email: 'ola@example.com',
    methods: const {SignInMethod.google, SignInMethod.email},
    createdAt: DateTime(2026, 3, 4, 12),
  );

  @override
  Future<void> sendPasswordReset({String? email}) async => resets++;
}
