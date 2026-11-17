import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../domain/models/allergy_models.dart';
import '../../app_view_model.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/widgets/history_sync_warning.dart';
import '../../core/widgets/status_badge.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppViewModel>();
    final profile = app.profile!;
    final l10n = context.l10n;
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/scan/barcode'),
        icon: const Icon(Icons.qr_code_scanner),
        label: Text(l10n.text('scanProduct')),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: app.refreshOnline,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 112),
            children: [
              Text(
                '${l10n.text('appName')} · ${profile.alias}',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 16),
              Card(
                color: const Color(0xFF087F5B),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.text('profileSummary'),
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        profile.restrictions
                            .map(l10n.restrictionName)
                            .join(' · '),
                        style: const TextStyle(
                          color: Color(0xFFE7FFF7),
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _ActionCard(
                      icon: Icons.qr_code_scanner,
                      label: l10n.text('scanBarcode'),
                      onTap: () => context.push('/scan/barcode'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _ActionCard(
                      key: const ValueKey('scan-label-action'),
                      icon: Icons.document_scanner_outlined,
                      label: l10n.text('scanLabel'),
                      onTap: () => context.push('/scan/ingredients'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 26),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.text('recentScans'),
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.go('/history'),
                    child: Text(l10n.text('history')),
                  ),
                ],
              ),
              if (app.history.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 28),
                  child: Center(child: Text(l10n.text('noScans'))),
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

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    child: InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            Icon(icon, size: 34, color: const Color(0xFF087F5B)),
            const SizedBox(height: 10),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    ),
  );
}

class _ScanTile extends StatelessWidget {
  const _ScanTile({required this.scan, required this.onTap});
  final ScanResult scan;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      onTap: onTap,
      leading: Icon(
        scan.source == ScanSource.barcode
            ? Icons.qr_code
            : Icons.receipt_long_outlined,
      ),
      title: Text(
        scan.product.name ??
            scan.product.barcode ??
            context.l10n.scanSource(scan.source),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        MaterialLocalizations.of(
          context,
        ).formatShortDate(scan.createdAt.toLocal()),
      ),
      trailing: SizedBox(width: 150, child: StatusBadge(status: scan.status)),
    ),
  );
}

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String _query = '';
  ResultStatus? _status;
  ScanSource? _source;
  bool _lastThirtyDays = false;
  bool _showDevice = true;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppViewModel>();
    final l10n = context.l10n;
    final now = DateTime.now();
    final showDevice = app.hasDeviceHistory && _showDevice;
    final scans = showDevice ? app.deviceHistory : app.onlineHistory;
    final filtered = scans
        .where((scan) {
          final query = _query.trim().toLowerCase();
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
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.text('history'),
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(fontWeight: FontWeight.w900),
                    ),
                  ),
                  if (scans.isNotEmpty ||
                      (showDevice && app.deviceHistoryWarning))
                    TextButton(
                      onPressed: () => _delete(
                        showDevice ? app.deleteDeviceScans : app.deleteAllScans,
                      ),
                      child: Text(l10n.text('deleteAll')),
                    ),
                ],
              ),
            ),
            if (app.hasDeviceHistory)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: SegmentedButton<bool>(
                  segments: [
                    ButtonSegment(
                      value: true,
                      label: Text(l10n.text('onThisDevice')),
                    ),
                    ButtonSegment(
                      value: false,
                      label: Text(l10n.text('onlineHistory')),
                    ),
                  ],
                  selected: {_showDevice},
                  onSelectionChanged: (value) {
                    setState(() => _showDevice = value.single);
                    if (!_showDevice) app.refreshOnline();
                  },
                ),
              ),
            if (showDevice && app.deviceHistoryWarning)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(l10n.text('deviceHistoryError')),
              ),
            if (!showDevice && app.hasDeviceHistory) const HistorySyncWarning(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: TextField(
                key: const ValueKey('history-search'),
                onChanged: (value) => setState(() => _query = value),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: l10n.text('searchHistory'),
                ),
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Row(
                children: [
                  for (final status in ResultStatus.values)
                    Padding(
                      padding: const EdgeInsets.only(right: 7),
                      child: FilterChip(
                        label: Text(_statusLabel(status, l10n)),
                        selected: _status == status,
                        onSelected: (selected) =>
                            setState(() => _status = selected ? status : null),
                      ),
                    ),
                  for (final source in ScanSource.values)
                    Padding(
                      padding: const EdgeInsets.only(right: 7),
                      child: FilterChip(
                        label: Text(l10n.scanSource(source)),
                        selected: _source == source,
                        onSelected: (selected) =>
                            setState(() => _source = selected ? source : null),
                      ),
                    ),
                  FilterChip(
                    label: Text(l10n.text('lastThirtyDays')),
                    selected: _lastThirtyDays,
                    onSelected: (selected) =>
                        setState(() => _lastThirtyDays = selected),
                  ),
                ],
              ),
            ),
            Expanded(
              child: scans.isEmpty
                  ? Center(child: Text(l10n.text('noScans')))
                  : filtered.isEmpty
                  ? Center(child: Text(l10n.text('noMatchingScans')))
                  : RefreshIndicator(
                      onRefresh: app.refreshOnline,
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final scan = filtered[index];
                          return Dismissible(
                            key: ValueKey(scan.id),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 24),
                              color: Theme.of(
                                context,
                              ).colorScheme.errorContainer,
                              child: const Icon(Icons.delete_outline),
                            ),
                            confirmDismiss: (_) async {
                              await _delete(() => app.deleteScan(scan.id));
                              return false;
                            },
                            child: _ScanTile(
                              scan: scan,
                              onTap: () => context.push('/result', extra: scan),
                            ),
                          );
                        },
                      ),
                    ),
            ),
          ],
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

  String _statusLabel(ResultStatus status, AppLocalizations l10n) =>
      switch (status) {
        ResultStatus.danger => l10n.text('danger'),
        ResultStatus.caution => l10n.text('caution'),
        ResultStatus.noConflictDetected => l10n.text('noConflict'),
        ResultStatus.inconclusive => l10n.text('inconclusive'),
      };
}
