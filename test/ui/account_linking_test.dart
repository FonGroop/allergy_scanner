import 'dart:async';
import 'dart:convert';

import 'package:allergy_scanner/data/services/account_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'localization_test.dart' show openApp;
import '../support/fakes.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets(
    'password visibility and keyboard dismissal work in the email form',
    (tester) async {
      final auth = RecordingAuth();
      await openEmail(tester, auth);
      await fillEmail(tester);
      final password = find.descendant(
        of: find.byKey(const ValueKey('account-password')),
        matching: find.byType(EditableText),
      );
      expect(tester.widget<EditableText>(password).obscureText, isTrue);
      await tester.tap(find.byTooltip('Show password'));
      await tester.pumpAndSettle();
      expect(tester.widget<EditableText>(password).obscureText, isFalse);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(auth.calls, 0);
    },
  );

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
    await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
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
      await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'This email already has an account. Use “I already have an account” to sign in.',
        ),
        findsOneWidget,
      );
      expect(find.byType(AlertDialog), findsOneWidget);
      auth.error = null;
      await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
      await tester.pumpAndSettle();
      expect(auth.calls, 2);
      expect(auth.submittedEmail, 'example@example.com');
      expect(auth.submittedPassword, ' example-password ');
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Create an account with email'), findsNothing);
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
      await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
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
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Create an account with email'),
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

  testWidgets('a guest can sign in to an existing email account', (
    tester,
  ) async {
    final auth = RecordingAuth();
    final app = await openApp(tester, 'en', auth: auth);
    app.router.go('/profile');
    await tester.pumpAndSettle();
    final existing = find.text('I already have an account');
    await tester.ensureVisible(existing);
    await tester.tap(existing);
    await tester.pumpAndSettle();
    expect(find.text('Sign in to an existing account?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();
    await fillEmail(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();
    expect(auth.signedIn, isTrue);
    expect(auth.calls, 0, reason: 'signing in must not link the guest');
    expect(auth.submittedEmail, 'example@example.com');
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Account linked.'), findsNothing);
    expect(find.text('Sign out'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a wrong password keeps the guest and allows a retry', (
    tester,
  ) async {
    final auth = RecordingAuth()
      ..signInError = FirebaseAuthException(code: 'invalid-credential');
    final app = await openApp(tester, 'pl', auth: auth);
    app.router.go('/profile');
    await tester.pumpAndSettle();
    final existing = find.text('Mam już konto');
    await tester.ensureVisible(existing);
    await tester.tap(existing);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Zaloguj się'));
    await tester.pumpAndSettle();
    await fillEmail(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Zaloguj się'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(auth.linked, isFalse);
    auth.signInError = null;
    await tester.tap(find.widgetWithText(FilledButton, 'Zaloguj się'));
    await tester.pumpAndSettle();
    expect(auth.signedIn, isTrue);
    expect(find.byType(AlertDialog), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an existing Google account is offered as a sign-in', (
    tester,
  ) async {
    final auth = RecordingAuth()
      ..error = FirebaseAuthException(code: 'credential-already-in-use');
    final app = await openApp(tester, 'en', auth: auth);
    app.router.go('/profile');
    await tester.pumpAndSettle();
    final google = find.text('Continue with Google');
    await tester.ensureVisible(google);
    await tester.tap(google);
    await tester.pumpAndSettle();
    expect(
      find.textContaining('This Google account already has a profile.'),
      findsOneWidget,
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();
    expect(auth.googleSignIns, 1);
    expect(auth.linked, isTrue);
    expect(find.text('Sign out'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sign out closes the profile and email sign-in restores it', (
    tester,
  ) async {
    final auth = RecordingAuth()..linked = true;
    final app = await openApp(tester, 'pl', auth: auth);
    app.router.go('/profile');
    await tester.pumpAndSettle();
    final signOut = find.text('Wyloguj się');
    await tester.ensureVisible(signOut);
    await tester.tap(signOut);
    await tester.pumpAndSettle();
    expect(auth.linked, isFalse);
    expect(find.text('Test'), findsNothing);
    app.router.go('/profile');
    await tester.pumpAndSettle();
    expect(find.text('Kontynuuj jako gość'), findsOneWidget);
    await tester.tap(find.text('Zaloguj się przez e-mail'));
    await tester.pumpAndSettle();
    await fillEmail(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Zaloguj się'));
    await tester.pumpAndSettle();
    expect(auth.linked, isTrue);
    expect(find.text('Test'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'signed-out users can create an account with email and password',
    (tester) async {
      final auth = RecordingAuth()..linked = true;
      final app = await openApp(tester, 'en', auth: auth);
      app.router.go('/profile');
      await tester.pumpAndSettle();
      final signOut = find.text('Sign out');
      await tester.ensureVisible(signOut);
      await tester.tap(signOut);
      await tester.pumpAndSettle();
      final apple = find.text('Continue with Apple');
      expect(
        apple,
        defaultTargetPlatform == TargetPlatform.android
            ? findsNothing
            : findsOneWidget,
      );
      expect(find.text('Sign in with email'), findsOneWidget);
      await tester.tap(find.text('Create an account with email'));
      await tester.pumpAndSettle();
      expect(find.byType(TextFormField), findsNWidgets(2));
      await fillEmail(tester);
      app.profiles.consent = null;
      app.profiles.profile = null;
      await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
      await tester.pumpAndSettle();
      expect(auth.created, isTrue);
      expect(auth.submittedEmail, 'example@example.com');
      expect(auth.submittedPassword, ' example-password ');
      expect(app.router.state.uri.path, '/onboarding');
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets(
    'a signed-out user can get a password reset link from the sign-in form',
    (tester) async {
      final auth = RecordingAuth()..linked = true;
      await openSignIn(tester, auth);
      final forgot = find.byKey(const ValueKey('forgot-password'));
      expect(forgot, findsOneWidget);

      // Only the email is needed, and it must be valid.
      await tester.tap(forgot);
      await tester.pumpAndSettle();
      expect(find.text('Enter a valid email address.'), findsOneWidget);
      expect(find.text('Enter your password.'), findsNothing);
      expect(auth.resetEmails, isEmpty);

      await tester.enterText(
        find.byKey(const ValueKey('account-email')),
        ' someone@example.com ',
      );
      await tester.tap(forgot);
      await tester.pumpAndSettle();
      expect(auth.resetEmails, ['someone@example.com']);
      expect(
        find.text(
          'If someone@example.com has an account, we sent it a link to set a '
          'new password. Check your inbox and spam folder.',
        ),
        findsOneWidget,
      );
      // The form stays open to sign in with the new password.
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(auth.signedIn, isFalse);

      // An unknown address gets the same answer, so it reveals nothing.
      auth.resetError = FirebaseAuthException(code: 'user-not-found');
      await tester.enterText(
        find.byKey(const ValueKey('account-email')),
        'nobody@example.com',
      );
      await tester.tap(forgot);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('password-reset-sent')), findsOneWidget);

      auth.resetError = FirebaseAuthException(code: 'too-many-requests');
      await tester.tap(forgot);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('password-reset-sent')), findsNothing);
      expect(
        find.text('Too many attempts. Please try again later.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('creating an account offers no password reset', (tester) async {
    final auth = RecordingAuth()..linked = true;
    await openSignIn(tester, auth, create: true);
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.byKey(const ValueKey('forgot-password')), findsNothing);
  });

  testWidgets('Android saves one export containing only the server response', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    const channel = MethodChannel('allergy_scanner/account_export');
    final messenger = tester.binding.defaultBinaryMessenger;
    final saves = <MethodCall>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      saves.add(call);
      return true;
    });
    try {
      final response = Completer<http.Response>();
      final requests = <http.Request>[];
      final service = AccountService(
        baseUrl: 'https://backend.test',
        authRepository: FakeAuthRepository(),
        client: MockClient((request) {
          requests.add(request);
          return response.future;
        }),
      );
      final app = await openApp(tester, 'pl', accountService: service);
      app.router.go('/profile');
      await tester.pumpAndSettle();
      final button = find.text('Eksportuj moje dane');
      await tester.ensureVisible(button);
      expect(button, findsOneWidget);
      expect(find.text('Eksportuj dane z tego telefonu'), findsNothing);
      await tester.tap(button);
      await tester.pump();
      await tester.tap(button);
      expect(requests.map((r) => r.method), ['GET']);
      expect(requests.single.url.path, '/v1/account/export');
      response.complete(
        http.Response.bytes(utf8.encode('{"alias":"Łukasz"}'), 200),
      );
      await tester.pumpAndSettle();
      expect(saves.single.method, 'saveJson');
      expect(jsonDecode(saves.single.arguments as String), {'alias': 'Łukasz'});
      expect(find.text('Zapisano plik z danymi.'), findsOneWidget);
    } finally {
      debugDefaultTargetPlatformOverride = null;
      messenger.setMockMethodCallHandler(channel, null);
    }
  });

  for (final submit in [false, true]) {
    testWidgets('closing focused email form (submit=$submit) is safe', (
      tester,
    ) async {
      final app = await openApp(tester, 'en');
      app.router.go('/profile');
      await tester.pumpAndSettle();
      final button = find.text('Create an account with email');
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
      final fields = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      );
      await tester.enterText(fields.first, 'example@example.com');
      await tester.enterText(fields.last, 'example-password');
      await tester.tap(
        submit
            ? find.widgetWithText(FilledButton, 'Create account')
            : find.text('Cancel'),
      );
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
  final button = find.text('Create an account with email');
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

/// Signs out, then opens the email sign-in (or account creation) form.
Future<void> openSignIn(
  WidgetTester tester,
  RecordingAuth auth, {
  bool create = false,
}) async {
  final app = await openApp(tester, 'en', auth: auth);
  app.router.go('/profile');
  await tester.pumpAndSettle();
  final signOut = find.text('Sign out');
  await tester.ensureVisible(signOut);
  await tester.tap(signOut);
  await tester.pumpAndSettle();
  await tester.tap(
    find.text(create ? 'Create an account with email' : 'Sign in with email'),
  );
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
  bool created = false;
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
  Future<void> createEmailPassword(String email, String password) async {
    submittedEmail = email;
    submittedPassword = password;
    created = true;
    linked = true;
  }

  @override
  Future<void> signOut() async => linked = false;
  bool signedIn = false;
  Object? signInError;
  final resetEmails = <String>[];
  Object? resetError;

  @override
  Future<void> sendPasswordReset({String? email}) async {
    if (resetError != null) throw resetError!;
    resetEmails.add(email!);
  }

  int googleSignIns = 0;

  @override
  Future<void> signInEmailPassword(String email, String password) async {
    submittedEmail = email;
    submittedPassword = password;
    if (signInError != null) throw signInError!;
    signedIn = true;
    linked = true;
  }

  @override
  Future<void> signInGoogle() async {
    googleSignIns++;
    linked = true;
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
