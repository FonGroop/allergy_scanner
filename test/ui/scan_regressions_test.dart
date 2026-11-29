import 'dart:async';

import 'package:allergy_scanner/app/app_dependencies.dart';
import 'package:allergy_scanner/data/repositories/scan_repositories.dart';
import 'package:allergy_scanner/data/services/app_environment.dart';
import 'package:allergy_scanner/domain/models/allergy_models.dart';
import 'package:allergy_scanner/domain/models/scan_failure.dart';
import 'package:go_router/go_router.dart';
import 'package:allergy_scanner/domain/repositories/repositories.dart';
import 'package:allergy_scanner/ui/app_view_model.dart';
import 'package:allergy_scanner/ui/core/localization/app_localizations.dart';
import 'package:allergy_scanner/ui/features/scan/barcode_scanner_screen.dart';
import 'package:allergy_scanner/ui/features/scan/ingredient_scanner_screen.dart';
import 'package:allergy_scanner/ui/features/scan/scan_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:provider/provider.dart';

import '../support/fakes.dart';

void main() {
  testWidgets('a rapid second camera tap cannot start another picker request', (
    tester,
  ) async {
    final pendingPicker = Completer<XFile?>();
    var pickerCalls = 0;
    await tester.pumpWidget(
      _harness(
        IngredientScannerScreen(
          ocrService: FakeOcrService(),
          pickImage: (_) {
            pickerCalls++;
            return pendingPicker.future;
          },
          cropImage: (_) async => null,
        ),
        LocalScanRepository(),
      ),
    );

    final cameraButton = find.byKey(const ValueKey('take-label-photo'));
    await tester.tap(cameraButton);
    await tester.pump();
    expect(tester.widget<FilledButton>(cameraButton).onPressed, isNull);

    await tester.tap(cameraButton);
    expect(pickerCalls, 1);

    pendingPicker.complete(null);
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(cameraButton).onPressed, isNotNull);
  });

  testWidgets(
    'iOS multiple_request is handled as a visible recoverable error',
    (tester) async {
      await _useTallSurface(tester);
      await tester.pumpWidget(
        _harness(
          IngredientScannerScreen(
            ocrService: FakeOcrService(),
            pickImage: (_) async => throw PlatformException(
              code: 'multiple_request',
              message: 'Cancelled by a second request',
            ),
            cropImage: (_) async => null,
          ),
          LocalScanRepository(),
        ),
      );

      await tester.tap(find.byKey(const ValueKey('take-label-photo')));
      await tester.pumpAndSettle();

      expect(
        find.text('Aparat jest już otwierany. Zaczekaj chwilę.'),
        findsOneWidget,
      );
    },
  );

  testWidgets('rapid barcode submissions call the repository only once', (
    tester,
  ) async {
    await _useTallSurface(tester);
    final repository = _PendingScanRepository();
    await tester.pumpWidget(
      _harness(
        const BarcodeScannerScreen(enableLiveScanner: false),
        repository,
      ),
    );
    await tester.enterText(find.byType(TextField), '5901234123457');

    final submit = find.byKey(const ValueKey('submit-barcode'));
    await tester.tap(submit);
    await tester.tap(submit);

    expect(repository.barcodeCalls, 1);
    repository.pending.completeError(StateError('Backend unavailable'));
    await tester.pumpAndSettle();
    expect(find.text('Coś poszło nie tak. Spróbuj ponownie.'), findsOneWidget);
    expect(find.textContaining('Backend unavailable'), findsNothing);
  });
  testWidgets(
    'OCR timeout preserves text, enables retry and ignores old response',
    (tester) async {
      await _useTallSurface(tester);
      final pending = Completer<OcrDocument>();
      final ocr = ControlledOcr()..next = pending.future;
      await tester.pumpWidget(
        _harness(
          IngredientScannerScreen(
            ocrService: ocr,
            ocrTimeout: const Duration(milliseconds: 100),
            pickImage: (_) async => XFile('/tmp/absent-label-original'),
            cropImage: (_) async => CroppedFile('/tmp/absent-label-crop'),
          ),
          LocalScanRepository(),
        ),
      );
      await tester.enterText(
        find.byKey(const ValueKey('ingredient-text')),
        'my text',
      );
      await tester.tap(find.byKey(const ValueKey('take-label-photo')));
      await tester.pump();
      expect(find.text('Odczytywanie składników…'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 101));
      await tester.pump();
      expect(
        find.textContaining('Odczyt zdjęcia trwał zbyt długo'),
        findsOneWidget,
      );
      expect(find.text('my text'), findsOneWidget);
      ocr.next = Future.value(_document('new text'));
      await tester.tap(find.byKey(const ValueKey('take-label-photo')));
      await tester.pumpAndSettle();
      expect(find.text('new text'), findsOneWidget);
      pending.complete(_document('late text'));
      await tester.pumpAndSettle();
      expect(find.text('late text'), findsNothing);
    },
  );

  testWidgets('cancel OCR allows manual entry and ignores completion', (
    tester,
  ) async {
    await _useTallSurface(tester);
    final pending = Completer<OcrDocument>();
    await tester.pumpWidget(
      _harness(
        IngredientScannerScreen(
          ocrService: ControlledOcr()..next = pending.future,
          pickImage: (_) async => XFile('/tmp/absent-label-original'),
          cropImage: (_) async => CroppedFile('/tmp/absent-label-crop'),
        ),
        LocalScanRepository(),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('take-label-photo')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('cancel-ocr')));
    await tester.pump();
    await tester.enterText(
      find.byKey(const ValueKey('ingredient-text')),
      'manual',
    );
    pending.complete(_document('late text'));
    await tester.pumpAndSettle();
    expect(find.text('manual'), findsOneWidget);
    expect(find.text('late text'), findsNothing);
  });

  testWidgets('camera and gallery add photos to one label review', (
    tester,
  ) async {
    await _useTallSurface(tester);
    final ocr = ControlledOcr()
      ..next = Future.value(_document('Ingredients:  oats, mi-\nlk powder,'));
    final repository = _PendingScanRepository();
    final sources = <ImageSource>[];
    await tester.pumpWidget(
      _harness(
        IngredientScannerScreen(
          ocrService: ocr,
          pickImage: (source) async {
            sources.add(source);
            return XFile('/tmp/absent-label-original');
          },
          cropImage: (_) async => CroppedFile('/tmp/absent-label-crop'),
        ),
        repository,
        locale: 'en',
      ),
    );

    final camera = find.byKey(const ValueKey('take-label-photo'));
    final gallery = find.byKey(const ValueKey('choose-label-photo'));
    final review = find.byKey(const ValueKey('ingredient-text'));
    final confirm = find.byKey(const ValueKey('complete-label-confirmation'));
    await tester.tap(camera);
    await tester.pumpAndSettle();
    expect(find.text('Add photo'), findsOneWidget);
    expect(
      tester.widget<TextField>(review).controller!.text,
      'Ingredients: oats, milk powder,',
    );
    const edited = 'Ingredients: oats, MILK powder,';
    await tester.enterText(review, edited);
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    ocr.next = Future.value(_document(''));
    await tester.tap(gallery);
    await tester.pumpAndSettle();
    expect(find.text(edited), findsOneWidget);

    ocr.next = Future.value(_document('milk powder, salt. May contain nuts.'));
    await tester.tap(gallery);
    await tester.pumpAndSettle();
    const merged = '$edited salt. May contain nuts.';
    expect(find.text(merged), findsOneWidget);
    expect(tester.widget<CheckboxListTile>(confirm).value, isFalse);

    ocr.next = Future.value(_document('May contain nuts.'));
    await tester.tap(camera);
    await tester.pumpAndSettle();
    expect(find.text(merged), findsOneWidget);
    expect(sources, [
      ImageSource.camera,
      ImageSource.gallery,
      ImageSource.gallery,
      ImageSource.camera,
    ]);

    await tester.tap(find.byKey(const ValueKey('analyze-ingredients')));
    expect(repository.analyzedText, merged);
    expect(repository.analyzedSource, ScanSource.labelOcr);
    repository.pending.completeError(StateError('Test finished'));
    await tester.pumpAndSettle();
  });

  for (final scenario in ['empty', 'permission', 'cancel crop', 'leave']) {
    testWidgets('label recovery: $scenario', (tester) async {
      await _useTallSurface(tester);
      final pending = Completer<OcrDocument>();
      await tester.pumpWidget(
        _harness(
          IngredientScannerScreen(
            ocrService: ControlledOcr()
              ..next = scenario == 'leave'
                  ? pending.future
                  : Future.value(_document('')),
            pickImage: (_) async {
              if (scenario == 'permission') {
                throw PlatformException(code: 'camera_access_denied');
              }
              return XFile('/tmp/absent-label-original');
            },
            cropImage: (_) async => scenario == 'cancel crop'
                ? null
                : CroppedFile('/tmp/absent-label-crop'),
          ),
          LocalScanRepository(),
        ),
      );
      await tester.tap(find.byKey(const ValueKey('take-label-photo')));
      await tester.pump();
      if (scenario == 'leave') {
        await tester.pumpWidget(const SizedBox());
        pending.complete(_document('late'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      } else {
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<FilledButton>(
                find.byKey(const ValueKey('take-label-photo')),
              )
              .onPressed,
          isNotNull,
        );
        if (scenario == 'empty') {
          expect(
            find.textContaining('Nie znaleziono czytelnego tekstu'),
            findsOneWidget,
          );
        }
        if (scenario == 'permission') {
          expect(find.textContaining('Odmówiono dostępu'), findsOneWidget);
        }
      }
    });
  }

  testWidgets(
    'cropper waits for native dismissal and recovers from presentation failure',
    (tester) async {
      await _useTallSurface(tester);
      var gate = Completer<void>();
      var crops = 0;
      await tester.pumpWidget(
        _harness(
          IngredientScannerScreen(
            ocrService: FakeOcrService(),
            pickImage: (_) async => XFile('/tmp/absent-label-original'),
            prepareCrop: () => gate.future,
            cropImage: (_) async {
              crops++;
              return null;
            },
          ),
          LocalScanRepository(),
        ),
      );
      await tester.tap(find.byKey(const ValueKey('take-label-photo')));
      await tester.pump();
      expect(crops, 0);
      gate.completeError(PlatformException(code: 'presentation_not_ready'));
      await tester.pumpAndSettle();
      expect(
        find.text('Coś poszło nie tak. Spróbuj ponownie.'),
        findsOneWidget,
      );
      gate = Completer<void>();
      await tester.tap(find.byKey(const ValueKey('take-label-photo')));
      await tester.pump();
      expect(crops, 0);
      gate.complete();
      await tester.pumpAndSettle();
      expect(crops, 1);
    },
  );

  for (final locale in ['pl', 'en']) {
    for (final kind in ScanFailureKind.values) {
      testWidgets(
        '$locale displays localized ${kind.name} without exception details',
        (tester) async {
          await _useTallSurface(tester);
          final repository = _PendingScanRepository();
          await tester.pumpWidget(
            _harness(
              const BarcodeScannerScreen(enableLiveScanner: false),
              repository,
              locale: locale,
            ),
          );
          await tester.enterText(find.byType(TextField), '5901234123457');
          await tester.tap(find.byKey(const ValueKey('submit-barcode')));
          repository.pending.completeError(ScanFailure(kind));
          await tester.pumpAndSettle();
          final message = AppLocalizations(Locale(locale)).text(kind.name);
          expect(message, isNot(kind.name));
          expect(find.text(message), findsOneWidget);
          expect(find.text('5901234123457'), findsOneWidget);
        },
      );
    }
  }

  for (final screen in ['barcode', 'ingredients']) {
    testWidgets('$screen opens result before stalled history completes', (
      tester,
    ) async {
      await _useTallSurface(tester);
      final repository = _PendingScanRepository()..stallHistory = true;
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => screen == 'barcode'
                ? const BarcodeScannerScreen(enableLiveScanner: false)
                : IngredientScannerScreen(
                    ocrService: FakeOcrService(),
                    enableImagePicker: false,
                  ),
          ),
          GoRoute(
            path: '/result',
            builder: (_, _) => const Scaffold(body: Text('Result opened')),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        _harness(const SizedBox(), repository, router: router),
      );
      if (screen == 'barcode') {
        await tester.enterText(find.byType(TextField), '5901234123457');
        await tester.tap(find.byKey(const ValueKey('submit-barcode')));
      } else {
        await tester.enterText(
          find.byKey(const ValueKey('ingredient-text')),
          'milk',
        );
        await tester.ensureVisible(
          find.byKey(const ValueKey('analyze-ingredients')),
        );
        await tester.pump();
        await tester.tap(find.byKey(const ValueKey('analyze-ingredients')));
      }
      final now = DateTime.now();
      repository.pending.complete(
        ScanResult(
          id: 'result',
          source: ScanSource.manual,
          status: ResultStatus.inconclusive,
          product: const ProductInfo(),
          evidence: [],
          matches: [],
          quality: const DataQuality(isComplete: false),
          createdAt: now,
          expiresAt: now.add(const Duration(days: 365)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Result opened'), findsOneWidget);
      await tester.pump(const Duration(seconds: 6));
      expect(tester.takeException(), isNull);
    });
  }
}

Future<void> _useTallSurface(WidgetTester tester) async {
  await tester.binding.setSurfaceSize(const Size(800, 1200));
  addTearDown(() => tester.binding.setSurfaceSize(null));
}

Widget _harness(
  Widget child,
  ScanRepository repository, {
  String locale = 'pl',
  GoRouter? router,
}) {
  const profile = SafetyProfile(
    alias: 'Me',
    subjectType: ProfileSubjectType.self,
    restrictions: [],
  );
  final dependencies = AppDependencies(
    environment: const AppEnvironment(
      name: 'test',
      apiBaseUrl: '',
      firebaseEnabled: false,
    ),
    authRepository: FakeAuthRepository(),
    profileRepository: MemoryProfileRepository(),
    scanRepository: repository,
    ocrService: FakeOcrService(),
  );
  return MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => AppViewModel(dependencies)),
      ChangeNotifierProvider(
        create: (_) => ScanViewModel(repository: repository, profile: profile),
      ),
    ],
    child: router == null
        ? MaterialApp(
            locale: Locale(locale),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizationsDelegate(),
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: child,
          )
        : MaterialApp.router(
            locale: Locale(locale),
            routerConfig: router,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizationsDelegate(),
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
          ),
  );
}

class _PendingScanRepository implements ScanRepository {
  final Completer<ScanResult> pending = Completer<ScanResult>();
  int barcodeCalls = 0;
  bool stallHistory = false;
  String? analyzedText;
  ScanSource? analyzedSource;

  @override
  Future<ScanResult> analyzeBarcode({
    required String barcode,
    required SafetyProfile profile,
    required String locale,
    List<CheckedPerson> household = const [],
  }) {
    barcodeCalls++;
    return pending.future;
  }

  @override
  Future<ScanResult> analyzeIngredients({
    required String text,
    required ScanSource source,
    required SafetyProfile profile,
    required bool userConfirmedCompleteLabel,
    required String locale,
    List<CheckedPerson> household = const [],
  }) {
    analyzedText = text;
    analyzedSource = source;
    return pending.future;
  }

  @override
  Future<void> deleteAllScans() async {}

  @override
  Future<void> deleteScan(String scanId) async {}

  @override
  Future<List<ScanResult>> loadHistory() =>
      stallHistory ? Completer<List<ScanResult>>().future : Future.value([]);
}

class ControlledOcr implements OcrService {
  Future<OcrDocument> next = Future.value(_document('text'));
  @override
  Future<OcrDocument> recognize(String imagePath) => next;
}

OcrDocument _document(String text) => OcrDocument(
  fullText: text,
  lines: [text],
  detectedLanguages: ['en'],
  engine: 'test',
);
