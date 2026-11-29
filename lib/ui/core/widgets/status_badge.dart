import 'package:flutter/material.dart';

import '../../../domain/models/allergy_models.dart';
import '../localization/app_localizations.dart';

class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.status, this.large = false});

  final ResultStatus status;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final presentation = statusPresentation(context, status);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: large ? 16 : 8,
        vertical: large ? 18 : 4,
      ),
      decoration: BoxDecoration(
        color: presentation.color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(large ? 10 : 4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            presentation.icon,
            color: presentation.color,
            size: large ? 28 : 17,
          ),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              presentation.label,
              style:
                  (large
                          ? Theme.of(context).textTheme.titleLarge
                          : Theme.of(context).textTheme.labelMedium)
                      ?.copyWith(color: presentation.color),
            ),
          ),
        ],
      ),
    );
  }
}

({String label, Color color, Color onColor, IconData icon}) statusPresentation(
  BuildContext context,
  ResultStatus status,
) {
  final l10n = context.l10n;
  final colors = Theme.of(context).colorScheme;
  final dark = colors.brightness == Brightness.dark;
  final onColor = dark ? const Color(0xff102419) : Colors.white;
  return switch (status) {
    ResultStatus.danger => (
      label: l10n.text('danger'),
      color: colors.error,
      onColor: onColor,
      icon: Icons.dangerous_outlined,
    ),
    ResultStatus.caution => (
      label: l10n.text('caution'),
      color: dark ? const Color(0xFFFFBB7D) : const Color(0xFF914006),
      onColor: onColor,
      icon: Icons.warning_amber_rounded,
    ),
    ResultStatus.noConflictDetected => (
      label: l10n.text('noConflict'),
      color: dark ? const Color(0xFF83D8A9) : const Color(0xFF05623F),
      onColor: onColor,
      icon: Icons.verified_outlined,
    ),
    ResultStatus.inconclusive => (
      label: l10n.text('inconclusive'),
      color: colors.onSurfaceVariant,
      onColor: onColor,
      icon: Icons.search_off_outlined,
    ),
  };
}
