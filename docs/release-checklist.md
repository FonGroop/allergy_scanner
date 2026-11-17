# Release checklist

## Automated gate

- [ ] `flutter analyze`, Flutter unit/widget tests, and the iOS integration flow pass.
- [ ] Android debug/release and iOS no-codesign builds pass at API 26 / iOS 15 minimums.
- [ ] Ruff, strict MyPy, Pytest, and real PostgreSQL integration tests pass.
- [ ] Fixture suite demonstrates zero green results for incomplete evidence and complete detection of approved EU-14 deterministic cases.
- [ ] OpenAPI and OFF adapter contract fixtures are reviewed after dependency upgrades.

## Cloud activation (owner credentials required)

- [ ] Configure separate development, staging, and production databases and Firebase sign-in environments.
- [ ] Register iOS/Android applications and configure anonymous, email, Google, and Apple sign-in.
- [ ] Deploy PostgreSQL migrations; verify UID isolation, persistence, expiry cleanup, backups, and a restore drill.
- [ ] Provision the VPS Docker stack, protected credentials, TLS/DNS, off-server backups, uptime checks, and alerts.
- [ ] Run App Check in monitoring mode, validate real devices, then enforce it in production.
- [ ] Register the actual Android APK/Play app signing SHA-256, select the App Check policy for its distribution channel, pass `android_play_integrity_test.dart` in profile mode on a physical device, and verify normal release startup (see deployment guide).
- [ ] Replace the placeholder OFF `User-Agent` support address. If using Cloudflare OCR correction, qualify the model on held-out labels and configure its token in protected server settings.

## Device and accessibility gate

- [ ] Validate at least 30 representative Polish/English labels on physical iPhone and Android devices, including poor light, glare, rotated labels, trace statements, and long/nested ingredients.
- [ ] Demonstrate offline OCR on small/current iPhones and Google/Samsung low-, mid-, and high-tier Android devices.
- [ ] Verify camera/permission recovery, temporary-image deletion, torch, retake, crop completeness, network cancellation, and unknown-barcode fallback.
- [ ] Verify VoiceOver, TalkBack, 200% text scaling, high contrast, minimum targets, and non-color status communication.

## Legal, medical, and store gate

- [ ] Approve GDPR/DPIA, explicit-consent, guardian/child data, export/deletion, privacy policy, and terms.
- [ ] Obtain medical wording review for all four result states and disclaimer/recovery text.
- [ ] Complete Open Food Facts attribution/license and product-image license review.
- [ ] Complete App Store/Play data-safety forms, permission descriptions, support/deletion URLs, signing, screenshots, and accessibility evidence.

## Rollout gate

- [ ] Internal QA, TestFlight, and Play internal tracks pass.
- [ ] Limited Polish beta reaches at least 99.5% crash-free sessions.
- [ ] Cached barcode p95 is under 2.5 seconds; uncached/parser timings are measured and cancellable.
- [ ] Stage production rollout with rollback-ready backend image, taxonomy pointer, database schema/backup, and LLM feature flag.
