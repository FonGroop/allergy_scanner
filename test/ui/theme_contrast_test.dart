import 'package:allergy_scanner/domain/models/allergy_models.dart';
import 'package:allergy_scanner/ui/core/localization/app_localizations.dart';
import 'package:allergy_scanner/ui/core/theme/app_theme.dart';
import 'package:allergy_scanner/ui/core/widgets/status_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

double contrast(Color a, Color b) {
  final first = a.computeLuminance();
  final second = b.computeLuminance();
  return first > second
      ? (first + 0.05) / (second + 0.05)
      : (second + 0.05) / (first + 0.05);
}

void main() {
  for (final brightness in Brightness.values) {
    testWidgets(
      'text, field borders and scan outcomes have contrast in $brightness',
      (tester) async {
        final theme = AppTheme.build(brightness);
        final colors = theme.colorScheme;
        for (final surface in [
          colors.surface,
          colors.surfaceContainerLow,
          colors.surfaceContainer,
          colors.primaryContainer,
        ]) {
          expect(
            contrast(colors.onSurface, surface),
            greaterThanOrEqualTo(4.5),
          );
          expect(
            contrast(colors.onSurfaceVariant, surface),
            greaterThanOrEqualTo(4.5),
          );
        }
        for (final (foreground, background) in [
          (Colors.white, AppTheme.profileGreen),
          (Colors.white, AppTheme.viewfinder),
          (const Color(0xffc8dece), AppTheme.viewfinder),
          (AppTheme.viewfinder, AppTheme.scanMint),
          (colors.onPrimary, colors.primary),
          (colors.primary, colors.surface),
          (colors.onError, colors.error),
          (colors.onPrimaryContainer, colors.primaryContainer),
        ]) {
          expect(contrast(foreground, background), greaterThanOrEqualTo(4.5));
        }
        expect(
          contrast(colors.outline, colors.surface),
          greaterThanOrEqualTo(3),
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            localizationsDelegates: const [AppLocalizationsDelegate()],
            home: Column(
              children: [
                for (final status in ResultStatus.values)
                  StatusBadge(status: status),
              ],
            ),
          ),
        );
        for (final badge in find.byType(StatusBadge).evaluate()) {
          final verdict = statusPresentation(
            badge,
            (badge.widget as StatusBadge).status,
          );
          expect(
            contrast(verdict.onColor, verdict.color),
            greaterThanOrEqualTo(4.5),
          );
          final box = tester.widget<Container>(
            find.descendant(
              of: find.byWidget(badge.widget),
              matching: find.byType(Container),
            ),
          );
          final ink = tester
              .widget<Text>(
                find.descendant(
                  of: find.byWidget(badge.widget),
                  matching: find.byType(Text),
                ),
              )
              .style!
              .color!;
          final tint = (box.decoration! as BoxDecoration).color!;
          for (final surface in [colors.surface, colors.surfaceContainerLow]) {
            expect(
              contrast(ink, Color.alphaBlend(tint, surface)),
              greaterThanOrEqualTo(4.5),
            );
          }
        }
      },
    );
  }
}
