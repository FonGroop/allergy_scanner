import 'package:allergy_scanner/src/app.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('app defaults to the barcode scanner flow', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const AllergyScannerApp(enableLiveScanner: false, enableImagePicker: false),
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
      const AllergyScannerApp(enableLiveScanner: false, enableImagePicker: false),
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
      const AllergyScannerApp(enableLiveScanner: false, enableImagePicker: false),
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
      const AllergyScannerApp(enableLiveScanner: false, enableImagePicker: false),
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
