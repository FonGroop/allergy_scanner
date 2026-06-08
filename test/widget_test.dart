import 'package:allergy_scanner/src/app.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('home screen exposes both scanning paths', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const AllergyScannerApp(enableLiveScanner: false, enableImagePicker: false),
    );

    expect(find.text('AllerScan'), findsOneWidget);
    expect(find.text('Open barcode scanner'), findsOneWidget);
    expect(find.text('Open photo scanner'), findsOneWidget);
  });

  testWidgets('manual barcode flow reaches result with disclaimer', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const AllergyScannerApp(enableLiveScanner: false, enableImagePicker: false),
    );

    await tester.tap(find.text('Open barcode scanner'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Use code'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pumpAndSettle();

    expect(find.text('Scan result'), findsOneWidget);
    expect(find.textContaining('This app is only an aid'), findsOneWidget);
  });
}
