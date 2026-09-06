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
    return Semantics(
      label: presentation.label,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: large ? 18 : 10,
          vertical: large ? 12 : 7,
        ),
        decoration: BoxDecoration(
          color: presentation.color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: presentation.color.withValues(alpha: 0.35)),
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
                style: TextStyle(
                  color: presentation.color,
                  fontWeight: FontWeight.w800,
                  fontSize: large ? 17 : 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

({String label, Color color, IconData icon}) statusPresentation(
  BuildContext context,
  ResultStatus status,
) {
  final l10n = context.l10n;
  return switch (status) {
    ResultStatus.danger => (
      label: l10n.text('danger'),
      color: const Color(0xFFB42318),
      icon: Icons.dangerous_outlined,
    ),
    ResultStatus.caution => (
      label: l10n.text('caution'),
      color: const Color(0xFFB54708),
      icon: Icons.warning_amber_rounded,
    ),
    ResultStatus.noConflictDetected => (
      label: l10n.text('noConflict'),
      color: const Color(0xFF067647),
      icon: Icons.verified_outlined,
    ),
    ResultStatus.inconclusive => (
      label: l10n.text('inconclusive'),
      color: const Color(0xFF475467),
      icon: Icons.help_outline,
    ),
  };
}
