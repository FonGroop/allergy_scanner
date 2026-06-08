import 'package:allergy_scanner/src/app.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('home screen shows refined scan dashboard', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const AllergyScannerApp(enableLiveScanner: false, enableImagePicker: false),
    );

    expect(find.text('Good morning, Sarah'), findsOneWidget);
    expect(find.text('Your Safety Profile'), findsOneWidget);
    expect(find.text('Scan Barcode'), findsOneWidget);
    expect(find.text('Scan Label'), findsOneWidget);
    expect(find.text('Dictionary'), findsOneWidget);
  });

  testWidgets('manual barcode flow reaches result with disclaimer', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const AllergyScannerApp(enableLiveScanner: false, enableImagePicker: false),
    );

    await tester.tap(find.text('Scan Barcode'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Use code'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pumpAndSettle();

    expect(find.text('Scan result'), findsOneWidget);
    expect(find.textContaining('This app is only an aid'), findsOneWidget);
  });
}
