import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'localization_test.dart' show openApp;
import '../support/fakes.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('invalid input stays in form and never reaches Firebase', (
    tester,
  ) async {
    final auth = RecordingAuth();
    await openEmail(tester, auth);
    await tester.enterText(
      find.byKey(const ValueKey('account-email')),
      'invalid',
    );
    await tester.enterText(
      find.byKey(const ValueKey('account-password')),
      '123',
    );
    await tester.tap(find.text('Link account'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(
      find.text('Choose a stronger password (at least 6 characters).'),
      findsOneWidget,
    );
    expect(auth.calls, 0);
  });

  testWidgets(
    'email failure allows correction and retry, success refreshes account',
    (tester) async {
      final auth = RecordingAuth()
        ..error = FirebaseAuthException(code: 'email-already-in-use');
      await openEmail(tester, auth);
      await fillEmail(tester);
      await tester.tap(find.text('Link account'));
      await tester.pumpAndSettle();
      expect(
        find.text('This account is already linked to another profile.'),
        findsOneWidget,
      );
      expect(find.byType(AlertDialog), findsOneWidget);
      auth.error = null;
      await tester.tap(find.text('Link account'));
      await tester.pumpAndSettle();
      expect(auth.calls, 2);
      expect(auth.submittedEmail, 'example@example.com');
      expect(auth.submittedPassword, ' example-password ');
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Use email and password'), findsNothing);
      expect(find.text('Account linked.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'pending email registration blocks repeat submissions and dismissal',
    (tester) async {
      final auth = RecordingAuth()..pending = Completer<void>();
      await openEmail(tester, auth);
      await fillEmail(tester);
      await tester.tap(find.text('Link account'));
      await tester.pump();
      await tester.tap(find.text('Link account'));
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(auth.calls, 1);
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(
        tester
            .widget<TextButton>(find.widgetWithText(TextButton, 'Cancel'))
            .onPressed,
        isNull,
      );
      auth.pending!.complete();
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Google blocks overlapping providers and handles cancellation', (
    tester,
  ) async {
    final auth = RecordingAuth()
      ..pending = Completer<void>()
      ..error = FirebaseAuthException(code: 'canceled');
    final app = await openApp(tester, 'en', auth: auth);
    app.router.go('/profile');
    await tester.pumpAndSettle();
    final google = find.text('Continue with Google');
    await tester.ensureVisible(google);
    await tester.tap(google);
    await tester.pump();
    await tester.tap(google);
    expect(auth.calls, 1);
    expect(
      tester
          .widget<OutlinedButton>(
            find.widgetWithText(OutlinedButton, 'Continue with Apple'),
          )
          .onPressed,
      isNull,
    );
    auth.pending!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Sign-in was cancelled.'), findsOneWidget);
    expect(
      tester
          .widget<OutlinedButton>(
            find.widgetWithText(OutlinedButton, 'Continue with Google'),
          )
          .onPressed,
      isNotNull,
    );
    expect(tester.takeException(), isNull);
  });

  for (final submit in [false, true]) {
    testWidgets('closing focused email form (submit=$submit) is safe', (
      tester,
    ) async {
      final app = await openApp(tester, 'en');
      app.router.go('/profile');
      await tester.pumpAndSettle();
      final button = find.text('Use email and password');
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
      final fields = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      );
      await tester.enterText(fields.first, 'example@example.com');
      await tester.enterText(fields.last, 'example-password');
      await tester.tap(find.text(submit ? 'Link account' : 'Cancel'));
      await tester.pump();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(AlertDialog), findsNothing);
    });
  }
}

Future<void> openEmail(WidgetTester tester, RecordingAuth auth) async {
  final app = await openApp(tester, 'en', auth: auth);
  app.router.go('/profile');
  await tester.pumpAndSettle();
  final button = find.text('Use email and password');
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

Future<void> fillEmail(WidgetTester tester) async {
  await tester.enterText(
    find.byKey(const ValueKey('account-email')),
    ' example@example.com ',
  );
  await tester.enterText(
    find.byKey(const ValueKey('account-password')),
    ' example-password ',
  );
}

class RecordingAuth extends FakeAuthRepository {
  int calls = 0;
  bool linked = false;
  Object? error;
  Completer<void>? pending;
  String? submittedEmail;
  String? submittedPassword;

  @override
  bool get isAnonymous => !linked;

  @override
  Future<void> linkEmailPassword(String email, String password) async {
    submittedEmail = email;
    submittedPassword = password;
    await _link();
  }

  @override
  Future<void> linkGoogle() => _link();

  Future<void> _link() async {
    calls++;
    await pending?.future;
    if (error != null) throw error!;
    linked = true;
  }
}
