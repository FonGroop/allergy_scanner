import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../domain/models/allergy_models.dart';
import '../../app_view_model.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/widgets/status_badge.dart';
import '../../core/widgets/history_sync_warning.dart';

class ResultScreen extends StatefulWidget {
  const ResultScreen({super.key, required this.result});

  final ScanResult result;

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  @override
  void initState() {
    super.initState();
    if (widget.result.status == ResultStatus.danger) {
      HapticFeedback.heavyImpact();
    }
  }

  @override
  Widget build(BuildContext context) {
    final result = widget.result;
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.text('resultTitle'))),
      body: ListView(
        key: ValueKey('result-${result.status.name}'),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          const HistorySyncWarning(),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StatusBadge(status: result.status, large: true),
                  if (result.product.name != null ||
                      result.product.barcode != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      result.product.name ?? result.product.barcode!,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (result.product.barcode != null &&
                        result.product.name != null)
                      Text(result.product.barcode!),
                  ],
                  if (result.product.source != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      '${result.product.source}${result.product.sourceUpdatedAt == null ? '' : ' · ${MaterialLocalizations.of(context).formatShortDate(result.product.sourceUpdatedAt!.toLocal())}'}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (result.matches.isNotEmpty) ...[
            const SizedBox(height: 14),
            for (final match in result.matches)
              Card(
                child: ListTile(
                  leading: Icon(
                    match.evidence.location == EvidenceLocation.mainIngredient
                        ? Icons.cancel_outlined
                        : Icons.warning_amber_rounded,
                  ),
                  title: Text(
                    '${match.restriction.displayName} → ${match.evidence.text}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    match.evidence.location == EvidenceLocation.mainIngredient
                        ? l10n.text('mainIngredient')
                        : l10n.text('traceStatement'),
                  ),
                ),
              ),
          ],
          if (!result.quality.isComplete) ...[
            const SizedBox(height: 14),
            Card(
              color: const Color(0xFFF2F4F7),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.text('inconclusive'),
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 7),
                    for (final reason in result.quality.reasons)
                      Text('• ${_reasonText(reason, l10n)}'),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          Card(
            color: const Color(0xFFFFF4E5),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline),
                  const SizedBox(width: 10),
                  Expanded(child: Text(l10n.text('disclaimer'))),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: () => context.go(
              result.source == ScanSource.barcode
                  ? '/scan/barcode'
                  : '/scan/ingredients',
            ),
            icon: const Icon(Icons.qr_code_scanner),
            label: Text(l10n.text('repeatScan')),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed:
                context.read<AppViewModel>().dependencies.accountService == null
                ? null
                : () => _report(context, result),
            icon: const Icon(Icons.flag_outlined),
            label: Text(l10n.text('reportResult')),
          ),
          TextButton(
            onPressed: () => context.go('/home'),
            child: Text(l10n.text('home')),
          ),
        ],
      ),
    );
  }

  Future<void> _report(BuildContext context, ScanResult result) async {
    final app = context.read<AppViewModel>();
    final controller = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(context.l10n.text('reportResult')),
        content: TextField(
          controller: controller,
          maxLength: 1000,
          maxLines: 4,
          decoration: InputDecoration(
            hintText: context.l10n.text('feedbackHint'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(context.l10n.text('send')),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await app.dependencies.accountService!.sendFeedback(
        scanId: result.id,
        category: 'incorrect_result',
        comment: controller.text.trim(),
        locale: app.locale.languageCode,
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.text('feedbackSent'))),
        );
      }
    }
    controller.dispose();
  }

  String _reasonText(DataQualityReason reason, AppLocalizations l10n) =>
      switch (reason) {
        DataQualityReason.offline => l10n.text('offlineResult'),
        DataQualityReason.userDidNotConfirmCompleteness => l10n.text(
          'completeConfirm',
        ),
        DataQualityReason.lowOcrQuality =>
          'The recognized text quality was too low.',
        DataQualityReason.incompleteLabel =>
          'The full ingredients area was not available.',
        DataQualityReason.missingProductData =>
          'The product database does not contain complete ingredient data.',
        DataQualityReason.serviceUnavailable =>
          'The analysis service is temporarily unavailable.',
        DataQualityReason.unresolvedIngredient =>
          'At least one ingredient could not be resolved reliably.',
      };
}
