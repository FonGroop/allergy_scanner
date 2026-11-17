import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../domain/catalog/ingredient_vocabulary.dart';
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
  bool _checkingAi = false;

  @override
  void initState() {
    super.initState();
    if (widget.result.status == ResultStatus.danger) {
      HapticFeedback.heavyImpact();
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppViewModel>();
    final isDevice = app.isDeviceResult(widget.result.id);
    final result = app.deviceResult(widget.result.id) ?? widget.result;
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.text('resultTitle'))),
      body: ListView(
        key: ValueKey('result-${result.status.name}'),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          if (!isDevice) const HistorySyncWarning(),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StatusBadge(status: result.status, large: true),
                  if (isDevice) ...[
                    const SizedBox(height: 8),
                    Text(l10n.text('onThisDevice')),
                  ],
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
                      '${l10n.productSource(result.product.source!)}${result.product.sourceUpdatedAt == null ? '' : ' · ${MaterialLocalizations.of(context).formatShortDate(result.product.sourceUpdatedAt!.toLocal())}'}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (result.matches.isNotEmpty) ...[
            const SizedBox(height: 14),
            for (final matches in _groupMatches(result.matches))
              _MatchCard(matches: matches),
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
          if (app.canCheckLabel(result.id) || _checkingAi)
            OutlinedButton.icon(
              key: const ValueKey('check-label-with-ai'),
              onPressed: _checkingAi ? null : () => _checkLabel(app, result.id),
              icon: const Icon(Icons.auto_awesome_outlined),
              label: Text(
                l10n.text(_checkingAi ? 'processing' : 'checkWithAi'),
              ),
            ),
          if (!isDevice)
            OutlinedButton.icon(
              onPressed: app.dependencies.accountService == null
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

  Future<void> _checkLabel(AppViewModel app, String id) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.text('checkWithAi')),
        content: Text(l10n.text('checkWithAiDisclosure')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.text('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.text('checkWithAi')),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || _checkingAi) return;
    setState(() => _checkingAi = true);
    String message;
    try {
      message = await app.checkLabel(id)
          ? 'aiCheckAddedMatch'
          : 'aiCheckNoMatch';
    } catch (_) {
      message = 'aiCheckFailed';
    }
    if (!mounted) return;
    setState(() => _checkingAi = false);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(context.l10n.text(message))));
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
            child: Text(context.l10n.text('cancel')),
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
        DataQualityReason.lowOcrQuality => l10n.text('lowOcrQuality'),
        DataQualityReason.incompleteLabel => l10n.text('incompleteLabel'),
        DataQualityReason.missingProductData => l10n.text('missingProductData'),
        DataQualityReason.serviceUnavailable => l10n.text('serviceUnavailable'),
        DataQualityReason.unresolvedIngredient => l10n.text(
          'unresolvedIngredient',
        ),
      };
}

// Group at presentation time too, so older history entries lose duplicate cards.
Iterable<List<RestrictionMatch>> _groupMatches(List<RestrictionMatch> matches) {
  final groups = <String, List<RestrictionMatch>>{};
  for (final match in matches) {
    final id =
        IngredientVocabulary.forRestriction(match.restriction)?.id ??
        match.restriction.id;
    groups.putIfAbsent(id, () => []).add(match);
  }
  return groups.values;
}

class _MatchCard extends StatelessWidget {
  const _MatchCard({required this.matches});
  final List<RestrictionMatch> matches;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final direct = matches.any(
      (match) =>
          match.evidence.location == EvidenceLocation.mainIngredient &&
          match.strength != MatchStrength.ambiguous,
    );
    return Card(
      child: ListTile(
        leading: Icon(
          direct ? Icons.cancel_outlined : Icons.warning_amber_rounded,
        ),
        title: Text(
          l10n.restrictionName(matches.first.restriction),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final location in EvidenceLocation.values)
              for (final uncertain in [false, true])
                if (matches.any(
                  (m) =>
                      m.evidence.location == location &&
                      (m.strength == MatchStrength.ambiguous) == uncertain,
                )) ...[
                  Text(
                    l10n.text(
                      uncertain
                          ? (location == EvidenceLocation.mainIngredient
                                ? 'possibleIngredient'
                                : 'possibleTrace')
                          : (location == EvidenceLocation.mainIngredient
                                ? 'mainIngredient'
                                : 'traceStatement'),
                    ),
                  ),
                  if (uncertain) Text(l10n.text('spellingMatchReview')),
                  for (final evidence in _uniqueEvidence(location, uncertain))
                    Text('• ${_evidenceText(evidence, l10n)}'),
                ],
          ],
        ),
      ),
    );
  }

  Iterable<IngredientEvidence> _uniqueEvidence(
    EvidenceLocation location,
    bool uncertain,
  ) {
    final evidence = <String, IngredientEvidence>{};
    for (final match in matches.where(
      (m) =>
          m.evidence.location == location &&
          (m.strength == MatchStrength.ambiguous) == uncertain,
    )) {
      final item = match.evidence;
      final key =
          IngredientVocabulary.byText(item.text)?.id ??
          normalizeIngredient(item.text);
      evidence.putIfAbsent(key, () => item);
    }
    return evidence.values;
  }

  String _evidenceText(IngredientEvidence evidence, AppLocalizations l10n) {
    final original = evidence.sourceSpan;
    if (original != null) {
      return normalizeIngredient(original) == normalizeIngredient(evidence.text)
          ? original
          : '$original → ${evidence.text}';
    }
    final canonicalId = evidence.canonicalId;
    return canonicalId == null
        ? evidence.text
        : l10n.ingredientName(canonicalId, evidence.text);
  }
}
