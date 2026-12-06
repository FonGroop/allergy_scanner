import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../domain/models/allergy_models.dart';
import '../../../domain/use_cases/household.dart';
import '../../app_view_model.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/widgets/history_sync_warning.dart';
import '../../core/widgets/status_badge.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/brand_wordmark.dart';
import '../../core/widgets/label_viewfinder.dart';
import '../../core/widgets/person_avatar.dart';
import '../profile/profile_screen.dart' show ProfileEditorScreen;

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppViewModel>();
    final profile = app.profile;
    if (profile == null) return const SizedBox.shrink();
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: app.refreshOnline,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: AppTheme.pageInsets(context, top: 24),
            children: [
              const BrandWordmark(),
              const SizedBox(height: 28),
              Text(
                l10n.text('scanProduct'),
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 16),
              const _LabelScanAction(key: ValueKey('scan-label-action')),
              const SizedBox(height: 12),
              Material(
                color: theme.colorScheme.surfaceContainerLow,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: theme.colorScheme.outlineVariant),
                ),
                child: ListTile(
                  key: const ValueKey('scan-barcode-action'),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  leading: Icon(
                    Icons.barcode_reader,
                    color: theme.colorScheme.primary,
                  ),
                  title: Text(
                    l10n.text('scanBarcode'),
                    style: theme.textTheme.titleMedium,
                  ),
                  subtitle: Text(l10n.text('barcodeActionHint')),
                  trailing: const Icon(Icons.arrow_forward_rounded, size: 20),
                  onTap: () => context.push('/scan/barcode'),
                ),
              ),
              const SizedBox(height: 12),
              const _CheckingForCard(key: ValueKey('checking-for')),
              const SizedBox(height: 32),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.text('recentScans'),
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  if (app.history.isNotEmpty)
                    TextButton(
                      onPressed: () => context.go('/history'),
                      child: Text(l10n.text('viewAllScans')),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              if (app.history.isEmpty)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.history_rounded),
                  title: Text(
                    l10n.text('noScans'),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                )
              else
                for (final scan in app.history.take(3))
                  _ScanTile(
                    scan: scan,
                    onTap: () => context.push('/result', extra: scan),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LabelScanAction extends StatelessWidget {
  const _LabelScanAction({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    return Material(
      color: AppTheme.viewfinder,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/scan/ingredients'),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
          child: Column(
            children: [
              const LabelViewfinder(),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.text('scanLabel'),
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l10n.text('labelActionHint'),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: const Color(0xffc8dece),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  const CircleAvatar(
                    radius: 23,
                    backgroundColor: AppTheme.scanMint,
                    foregroundColor: AppTheme.viewfinder,
                    child: Icon(Icons.document_scanner_outlined),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScanTile extends StatelessWidget {
  const _ScanTile({required this.scan, required this.onTap, this.onDevice});

  final ScanResult scan;
  final VoidCallback onTap;

  /// Where the scan is kept, shown when the list mixes both places.
  final bool? onDevice;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      border: Border(
        bottom: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
    ),
    child: ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(vertical: 6),
      leading: Icon(
        scan.source == ScanSource.barcode
            ? Icons.barcode_reader
            : Icons.receipt_long_outlined,
      ),
      title: Text(
        scan.product.name ??
            scan.product.barcode ??
            context.l10n.scanSource(scan.source),
        style: Theme.of(context).textTheme.titleMedium,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Wrap(
          spacing: 10,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            StatusBadge(status: scan.status),
            if (_atRisk(scan) case final names?)
              Text(
                names,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            if (onDevice case final device?)
              Tooltip(
                message: context.l10n.text(
                  device ? 'onThisDevice' : 'onlineHistory',
                ),
                child: Icon(
                  device ? Icons.smartphone_outlined : Icons.cloud_outlined,
                  size: 16,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            Text(
              MaterialLocalizations.of(
                context,
              ).formatShortDate(scan.createdAt.toLocal()),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
      trailing: const Icon(Icons.chevron_right),
    ),
  );
}

/// For a household scan, the people the product is not fine for.
String? _atRisk(ScanResult scan) {
  if (scan.checkedFor.length < 2) return null;
  final names = [
    for (final verdict in Household.verdicts(scan))
      if (verdict.status == ResultStatus.danger ||
          verdict.status == ResultStatus.caution)
        verdict.person.alias,
  ];
  return names.isEmpty ? null : names.join(', ');
}

/// Which scans the history tab lists: everything, or one place they are kept.
enum _HistoryView { all, device, online }

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  ResultStatus? _status;
  ScanSource? _source;
  bool _lastThirtyDays = false;
  _HistoryView _view = _HistoryView.all;
  bool _filtersOpen = false;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppViewModel>();
    final l10n = context.l10n;
    final now = DateTime.now();
    final view = app.hasDeviceHistory ? _view : _HistoryView.online;
    final showDevice = view == _HistoryView.device;
    final showAll = view == _HistoryView.all;
    final scans = switch (view) {
      _HistoryView.all => app.history,
      _HistoryView.device => app.deviceHistory,
      _HistoryView.online => app.onlineHistory,
    };
    final hasOnline = app.dependencies.environment.apiBaseUrl.isNotEmpty;
    final query = _search.text.trim().toLowerCase();
    final filtered = scans
        .where((scan) {
          final searchable = [
            scan.product.name,
            scan.product.brand,
            scan.product.barcode,
            ...scan.matches.map((match) => match.evidence.text),
            ...scan.matches.map(
              (match) => l10n.restrictionName(match.restriction),
            ),
          ].whereType<String>().join(' ').toLowerCase();
          return (query.isEmpty || searchable.contains(query)) &&
              (_status == null || scan.status == _status) &&
              (_source == null || scan.source == _source) &&
              (!_lastThirtyDays || now.difference(scan.createdAt).inDays <= 30);
        })
        .toList(growable: false);
    final filterCount = [
      _status != null,
      _source != null,
      _lastThirtyDays,
    ].where((active) => active).length;
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: app.refreshOnline,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverPadding(
                padding: AppTheme.pageInsets(context, bottom: 0),
                sliver: SliverList.list(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.text('history'),
                            style: Theme.of(context).textTheme.headlineMedium,
                          ),
                        ),
                        if (scans.isNotEmpty ||
                            (view != _HistoryView.online &&
                                app.deviceHistoryWarning))
                          IconButton(
                            tooltip: l10n.text('deleteAll'),
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () => _confirmDeleteAll(
                              switch (view) {
                                _HistoryView.all => () async {
                                  await app.deleteDeviceScans();
                                  if (hasOnline) await app.deleteAllScans();
                                },
                                _HistoryView.device => app.deleteDeviceScans,
                                _HistoryView.online => app.deleteAllScans,
                              },
                              message: switch (view) {
                                _HistoryView.all when hasOnline =>
                                  'historyAllDelete',
                                _HistoryView.online when hasOnline =>
                                  'historyOnlineDelete',
                                _ => 'historyDeviceDelete',
                              },
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (app.hasDeviceHistory)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: SegmentedButton<_HistoryView>(
                          key: const ValueKey('history-view'),
                          showSelectedIcon: false,
                          expandedInsets: EdgeInsets.zero,
                          segments: [
                            ButtonSegment(
                              value: _HistoryView.all,
                              label: Text(l10n.text('historyAll')),
                            ),
                            ButtonSegment(
                              value: _HistoryView.device,
                              icon: const Icon(Icons.smartphone_outlined),
                              label: Text(l10n.text('historyDevice')),
                            ),
                            ButtonSegment(
                              value: _HistoryView.online,
                              icon: const Icon(Icons.cloud_outlined),
                              label: Text(l10n.text('historyOnline')),
                            ),
                          ],
                          selected: {view},
                          onSelectionChanged: (value) {
                            setState(() => _view = value.single);
                            if (_view != _HistoryView.device) {
                              app.refreshOnline();
                            }
                          },
                        ),
                      ),
                    if (view != _HistoryView.online && app.deviceHistoryWarning)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          l10n.text('deviceHistoryError'),
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: Theme.of(context).colorScheme.error,
                              ),
                        ),
                      ),
                    if (!showDevice && hasOnline) const HistorySyncWarning(),
                    TextField(
                      key: const ValueKey('history-search'),
                      controller: _search,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.search),
                        labelText: l10n.text('searchHistory'),
                      ),
                    ),
                    if (scans.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: () =>
                              setState(() => _filtersOpen = !_filtersOpen),
                          icon: Icon(
                            _filtersOpen ? Icons.expand_less : Icons.tune,
                          ),
                          label: Text(
                            filterCount == 0
                                ? l10n.text('filters')
                                : '${l10n.text("filters")} ($filterCount)',
                          ),
                        ),
                      ),
                      if (_filtersOpen)
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            for (final status in ResultStatus.values)
                              FilterChip(
                                label: Text(_statusLabel(status, l10n)),
                                selected: _status == status,
                                onSelected: (selected) => setState(
                                  () => _status = selected ? status : null,
                                ),
                              ),
                            for (final source in ScanSource.values)
                              FilterChip(
                                label: Text(l10n.scanSource(source)),
                                selected: _source == source,
                                onSelected: (selected) => setState(
                                  () => _source = selected ? source : null,
                                ),
                              ),
                            FilterChip(
                              label: Text(l10n.text('lastThirtyDays')),
                              selected: _lastThirtyDays,
                              onSelected: (selected) =>
                                  setState(() => _lastThirtyDays = selected),
                            ),
                            if (filterCount > 0)
                              TextButton(
                                onPressed: () => setState(() {
                                  _status = null;
                                  _source = null;
                                  _lastThirtyDays = false;
                                }),
                                child: Text(l10n.text('clearFilters')),
                              ),
                          ],
                        ),
                    ],
                    if (filtered.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 36),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.receipt_long_outlined,
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              l10n.text(
                                scans.isEmpty ? 'noScans' : 'noMatchingScans',
                              ),
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            if (scans.isEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                l10n.text('noHistoryHint'),
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurfaceVariant,
                                    ),
                              ),
                            ],
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              SliverPadding(
                padding: AppTheme.pageInsets(context, top: 4),
                sliver: SliverList.builder(
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final scan = filtered[index];
                    return Dismissible(
                      key: ValueKey(scan.id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 24),
                        color: Theme.of(context).colorScheme.errorContainer,
                        child: const Icon(Icons.delete_outline),
                      ),
                      confirmDismiss: (_) async {
                        await _delete(() => app.deleteScan(scan.id));
                        return false;
                      },
                      child: _ScanTile(
                        scan: scan,
                        onDevice: showAll && app.hasDeviceHistory
                            ? app.isDeviceResult(scan.id)
                            : null,
                        onTap: () => context.push('/result', extra: scan),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _delete(Future<void> Function() action) async {
    try {
      await action();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.text('deleteFailed'))),
      );
    }
  }

  Future<void> _confirmDeleteAll(
    Future<void> Function() action, {
    required String message,
  }) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(l10n.text('deleteAll')),
        content: Text(l10n.text(message)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.text('cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.text('delete')),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) await _delete(action);
  }

  String _statusLabel(ResultStatus status, AppLocalizations l10n) =>
      switch (status) {
        ResultStatus.danger => l10n.text('danger'),
        ResultStatus.caution => l10n.text('caution'),
        ResultStatus.noConflictDetected => l10n.text('noConflict'),
        ResultStatus.inconclusive => l10n.text('inconclusive'),
      };
}

/// Who products are checked for, with a quick way to change it.
class _CheckingForCard extends StatelessWidget {
  const _CheckingForCard({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppViewModel>();
    final profile = app.profile!;
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final people = app.selectedPeople;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
    );
    if (!app.isHousehold) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Material(
            shape: shape,
            color: colors.primaryContainer,
            child: ListTile(
              shape: shape,
              contentPadding: const EdgeInsets.fromLTRB(16, 6, 12, 6),
              onTap: () => context.go('/profile'),
              leading: PersonAvatar.of(profile),
              title: Text(profile.alias, style: theme.textTheme.titleMedium),
              subtitle: Text(
                profile.restrictions.isEmpty
                    ? l10n.text('profileTitle')
                    : profile.restrictions
                          .map(l10n.restrictionName)
                          .join(' · '),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: const Icon(Icons.chevron_right),
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              key: const ValueKey('add-family-member'),
              onPressed: () => context.push(
                '/profile/member/${ProfileEditorScreen.newMemberId}',
              ),
              icon: const Icon(Icons.person_add_alt_1_outlined, size: 20),
              label: Text(l10n.text('addFamilyMember')),
            ),
          ),
        ],
      );
    }
    final everyone = app.checksEveryone;
    final allergens = {
      for (final person in people)
        for (final restriction in person.restrictions)
          l10n.restrictionName(restriction),
    };
    return Material(
      shape: shape,
      color: colors.primaryContainer,
      child: InkWell(
        customBorder: shape,
        onTap: () => showWhoWillEatSheet(context),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
          child: Row(
            children: [
              AvatarStack(people: people),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.text('checkingFor'),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colors.onPrimaryContainer,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      everyone
                          ? '${l10n.text('everyone')} (${people.length})'
                          : people.map((person) => person.alias).join(', '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: colors.onPrimaryContainer,
                      ),
                    ),
                    if (allergens.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        allergens.join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                l10n.text('change'),
                style: theme.textTheme.labelLarge?.copyWith(
                  color: colors.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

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
