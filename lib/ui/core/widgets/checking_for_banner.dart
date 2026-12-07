import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app_view_model.dart';
import '../localization/app_localizations.dart';
import 'person_avatar.dart';
import 'who_will_eat_sheet.dart';

/// Shows who the current scan is checked for, and lets the user change it
/// right there. Hidden for a single-person household.
class CheckingForBanner extends StatelessWidget {
  const CheckingForBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppViewModel>();
    if (!app.isHousehold) return const SizedBox.shrink();
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final people = app.selectedPeople;
    final names = app.checksEveryone
        ? '${l10n.text('everyone')} (${people.length})'
        : people.map((person) => person.alias).join(', ');
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: colors.primaryContainer,
        shape: shape,
        child: InkWell(
          key: const ValueKey('checking-for-picker'),
          customBorder: shape,
          onTap: () => showWhoWillEatSheet(context),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
            child: Row(
              children: [
                AvatarStack(people: people, radius: 15),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    l10n.format('checkingForScan', {'names': names}),
                    key: const ValueKey('checking-for-banner'),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: colors.onPrimaryContainer,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  l10n.text('change'),
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: colors.primary,
                  ),
                ),
                Icon(Icons.chevron_right, color: colors.primary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
