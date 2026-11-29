# Authentication for device testing

The profile screen upgrades the current anonymous Firebase account by linking
email/password, Google, or Apple credentials. Successful linking retains the
Firebase UID, so the backend profile and scan history remain attached to the
same account. A credential already used by another account is reported to the
user; the app does not silently switch accounts or merge health profiles.
Linked users can sign out from Profile. With no restored Firebase session, the
app lets users create an account directly with email and password, sign in to
an existing account, or continue as a guest. Android offers email and Google
on both account screens. iOS also offers Apple. Signing back in loads the
account associated with those credentials.

## Firebase setup

- Enable Anonymous and Email/Password in Firebase Authentication → Sign-in method.
- Enable Google and set the public project name/support email.
- Register the signing certificate's SHA-1 and SHA-256 for each Android build.
  Debug, local release, and Play App Signing certificates may differ.
- Download the updated `android/app/google-services.json` after enabling Google.
  It must contain the Android OAuth client and a web client (`client_type: 3`).
- Android uses the official `google_sign_in` plugin to obtain an ID token, then
  `linkWithCredential`. Generic `linkWithProvider(GoogleAuthProvider())` does not
  implement the native Google flow correctly.
- For iOS, refresh `ios/Runner/GoogleService-Info.plist`, set `GIDClientID` in
  `Info.plist`, and register its reversed client ID in `CFBundleURLTypes`.
- Apple is a separate setup: enable its Firebase provider and configure Sign in
  with Apple in the Apple Developer account and app signing entitlements before
  device testing. It was not enabled or verified during the Android fix.

Keep downloaded project configuration and signing keys out of source control.
Do not disable App Check or email enumeration protection to resolve sign-in
configuration errors.

## Verification

```sh
flutter test test/ui/account_linking_test.dart test/data/auth_repository_test.dart
flutter analyze
flutter test integration_test/account_linking_test.dart -d DEVICE_ID \
  --dart-define-from-file=config/remote-test.android.json \
  --dart-define=RUN_LIVE_AUTH_TESTS=true
```

The opt-in native integration test creates a separate Firebase app instance and
a disposable email account. It verifies anonymous linking, password sign-in,
and UID preservation, then deletes the test account. It does not access backend
health records or change the installed user's default Firebase session.
Rebuild and reinstall the normal app after running an integration test.

The email dialog owns its text controllers until the dialog route is disposed,
including the exit animation. Input validation and Firebase failures remain in
the form; pending requests disable duplicate submissions. Regression tests cover
focused-field dismissal, cancellation, validation, retry, account refresh, and
Google cancellation/configuration failures.
