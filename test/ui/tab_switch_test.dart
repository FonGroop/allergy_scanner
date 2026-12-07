import 'package:allergy_scanner/ui/app_view_model.dart';
import 'package:allergy_scanner/ui/features/home/home_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'localization_test.dart' show openApp;

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final gap in [0, 1, 16, 100, 400]) {
    testWidgets(
      'the chosen tab survives an app refresh $gap ms after switching',
      (tester) async {
        final app = await openApp(tester, 'en');
        final vm = Provider.of<AppViewModel>(
          tester.element(find.byType(HomeScreen)),
          listen: false,
        );
        await tester.tap(find.text('History').last);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Profile').last);
        await tester.pump(Duration(milliseconds: gap));
        vm.notifyListeners();
        await tester.pumpAndSettle();
        expect(
          app.router.routerDelegate.currentConfiguration.uri.path,
          '/profile',
        );
        await vm.refreshOnline();
        await tester.pumpAndSettle();
        expect(
          app.router.routerDelegate.currentConfiguration.uri.path,
          '/profile',
        );
      },
    );
  }
}
