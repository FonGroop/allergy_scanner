import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app_view_model.dart';
import '../localization/app_localizations.dart';
import 'person_avatar.dart';

/// Lets the user pick who will eat the next scanned product.
Future<void> showWhoWillEatSheet(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => ChangeNotifierProvider.value(
        value: context.read<AppViewModel>(),
        child: const _WhoWillEatSheet(),
      ),
    );

class _WhoWillEatSheet extends StatefulWidget {
  const _WhoWillEatSheet();

  @override
  State<_WhoWillEatSheet> createState() => _WhoWillEatSheetState();
}

class _WhoWillEatSheetState extends State<_WhoWillEatSheet> {
  late Set<String> _chosen;

  @override
  void initState() {
    super.initState();
    _chosen = {
      for (final person in context.read<AppViewModel>().selectedPeople)
        person.id,
    };
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppViewModel>();
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final household = app.household;
    final all = _chosen.length == household.length;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.text('whoWillEat'), style: theme.textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(
            l10n.text('whoWillEatHint'),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          CheckboxListTile(
            key: const ValueKey('choose-everyone'),
            contentPadding: EdgeInsets.zero,
            value: all,
            onChanged: (_) => setState(
              () => _chosen = all
                  ? {household.first.id}
                  : {for (final person in household) person.id},
            ),
            title: Text(
              '${l10n.text('everyone')} (${household.length})',
              style: theme.textTheme.titleMedium,
            ),
            secondary: AvatarStack(people: household, radius: 14),
          ),
          const Divider(),
          for (final (index, person) in household.indexed)
            CheckboxListTile(
              key: ValueKey('choose-${person.id}'),
              contentPadding: EdgeInsets.zero,
              value: _chosen.contains(person.id),
              // Keep at least one person, so a scan always has a profile.
              onChanged: _chosen.length == 1 && _chosen.contains(person.id)
                  ? null
                  : (selected) => setState(() {
                      _chosen = {..._chosen};
                      selected == true
                          ? _chosen.add(person.id)
                          : _chosen.remove(person.id);
                    }),
              secondary: PersonAvatar.of(person),
              title: Text(person.alias, style: theme.textTheme.titleMedium),
              subtitle: Text(
                [
                  l10n.relation(person.subjectType, owner: index == 0),
                  if (person.restrictions.isNotEmpty)
                    person.restrictions.map(l10n.restrictionName).join(', '),
                ].join(' · '),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          const SizedBox(height: 16),
          FilledButton(
            key: const ValueKey('confirm-who'),
            onPressed: () async {
              Navigator.pop(context);
              await app.setSelection(_chosen);
            },
            child: Text(l10n.text('done')),
          ),
        ],
      ),
    );
  }
}
