import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app_view_model.dart';
import '../localization/app_localizations.dart';
import 'person_avatar.dart';

/// Reminds the user who the current scan is checked for. Hidden for a
/// single-person household.
class CheckingForBanner extends StatelessWidget {
  const CheckingForBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppViewModel>();
    if (!app.isHousehold) return const SizedBox.shrink();
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final people = app.selectedPeople;
    final names = app.checksEveryone
        ? '${l10n.text('everyone')} (${people.length})'
        : people.map((person) => person.alias).join(', ');
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          AvatarStack(people: people, radius: 13),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              l10n.format('checkingForScan', {'names': names}),
              key: const ValueKey('checking-for-banner'),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
