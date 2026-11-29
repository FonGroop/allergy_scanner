import 'package:allergy_scanner/domain/models/allergy_models.dart';
import 'package:allergy_scanner/ui/app_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'localization_test.dart' show openApp;

void main() {
  testWidgets(
    'history filters can be closed and cleared without losing scans',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final app = await openApp(tester, 'en');
      final model = tester
          .element(find.byType(NavigationBar))
          .read<AppViewModel>();
      for (final status in [ResultStatus.danger, ResultStatus.caution]) {
        model.acceptScanResult(
          ScanResult(
            id: status.name,
            source: ScanSource.manual,
            status: status,
            product: ProductInfo(name: 'Product ${status.name}'),
            evidence: [],
            matches: [],
            quality: const DataQuality(isComplete: true),
            createdAt: DateTime.now(),
            expiresAt: DateTime.now().add(const Duration(days: 1)),
          ),
        );
      }
      app.router.go('/history');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Filters'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilterChip, 'Conflict detected'));
      await tester.pumpAndSettle();
      expect(find.text('Product caution'), findsNothing);
      await tester.tap(find.text('Filters (1)'));
      await tester.pumpAndSettle();
      expect(find.byType(FilterChip), findsNothing);
      expect(find.text('Product danger'), findsOneWidget);
      await tester.tap(find.text('Filters (1)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Clear filters'));
      await tester.pumpAndSettle();
      expect(find.text('Product caution'), findsOneWidget);
      await tester.tap(find.byTooltip('Delete all history'));
      await tester.pumpAndSettle();
      expect(
        find.text('Permanently remove all scans saved on this device?'),
        findsOneWidget,
      );
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(model.onlineHistory, hasLength(2));
    },
  );
}
