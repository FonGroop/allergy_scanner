import 'package:allergy_scanner/src/app.dart';
import 'package:allergy_scanner/src/models/scan_models.dart';
import 'package:allergy_scanner/src/services/app_services.dart';
import 'package:allergy_scanner/src/services/barcode_lookup_service.dart';
import 'package:allergy_scanner/src/services/ingredient_structuring_service.dart';
import 'package:allergy_scanner/src/services/ocr_service.dart';
import 'package:allergy_scanner/src/services/safety_evaluation_service.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeBarcodeLookupService implements BarcodeLookupService {
  @override
  Future<BarcodeLookupResult> lookupByBarcode(String barcode) async {
    final normalized = barcode.trim();
    if (normalized == '5900820000011') {
      return const BarcodeLookupResult(
        barcode: '5900820000011',
        status: BarcodeLookupStatus.found,
        productName: 'Łaciate Milk 3.2%',
        extraction: IngredientExtraction(
          mainIngredients: ['milk'],
          traceIngredients: [],
        ),
        message: 'Product found in Open Food Facts.',
      );
    }
    return const BarcodeLookupResult(
      barcode: 'unknown',
      status: BarcodeLookupStatus.notFound,
      extraction: IngredientExtraction(mainIngredients: [], traceIngredients: []),
      message: 'Product not found in Open Food Facts. Continue with ingredient scanning.',
    );
  }
}

class _FakeOcrService implements OcrService {
  @override
  Future<String> extractText(String imagePath) async {
    return 'Ingredients: oats, sunflower oil, salt. May contain milk and peanuts.';
  }
}

class _FakeIngredientStructuringService implements IngredientStructuringService {
  @override
  Future<IngredientExtraction> structure(String rawText) async {
    return const IngredientExtraction(
      mainIngredients: ['oats', 'sunflower oil', 'salt'],
      traceIngredients: ['milk', 'peanuts'],
    );
  }
}

AppServices _testServices() {
  return AppServices(
    barcodeLookupService: _FakeBarcodeLookupService(),
    ocrService: _FakeOcrService(),
    ingredientStructuringService: _FakeIngredientStructuringService(),
    safetyEvaluationService: SafetyEvaluationService(),
  );
}

void main() {
  testWidgets('app defaults to the barcode scanner flow', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      AllergyScannerApp(
        services: _testServices(),
        enableLiveScanner: false,
        enableImagePicker: false,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Barcode scanner'), findsOneWidget);
    expect(find.textContaining('Start with the barcode'), findsOneWidget);
    expect(find.text('Scan ingredients instead'), findsOneWidget);
  });

  testWidgets('manual barcode flow reaches result with disclaimer', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      AllergyScannerApp(
        services: _testServices(),
        enableLiveScanner: false,
        enableImagePicker: false,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Use code'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pumpAndSettle();

    expect(find.text('Scan result'), findsOneWidget);
    expect(find.textContaining('This app is only an aid'), findsOneWidget);
  });

  testWidgets('unknown barcode keeps ingredient fallback available', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      AllergyScannerApp(
        services: _testServices(),
        enableLiveScanner: false,
        enableImagePicker: false,
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, '0000000000000');
    await tester.tap(find.text('Use code'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Continue with ingredient scanning'),
      findsOneWidget,
    );
    expect(find.text('Scan ingredients instead'), findsOneWidget);
  });

  testWidgets('manual ingredient fallback reaches result', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      AllergyScannerApp(
        services: _testServices(),
        enableLiveScanner: false,
        enableImagePicker: false,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Scan ingredients instead'));
    await tester.pumpAndSettle();

    expect(find.text('Ingredient scanner'), findsOneWidget);

    await tester.tap(find.text('Analyze typed ingredients'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pumpAndSettle();

    expect(find.text('Scan result'), findsOneWidget);
    expect(find.textContaining('Possible cross-contamination'), findsOneWidget);
  });
}
