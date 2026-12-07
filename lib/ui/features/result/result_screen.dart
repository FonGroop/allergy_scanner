import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../domain/catalog/ingredient_vocabulary.dart';
import '../../../domain/models/allergy_models.dart';
import '../../app_view_model.dart';
import '../../core/theme/app_theme.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/widgets/person_avatar.dart';
import '../../core/widgets/status_badge.dart';
import '../../../domain/use_cases/household.dart';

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
    // A report needs the scan on the server; one made offline gets there soon.
    final canReport = !app.isPendingUpload(widget.result.id);
    final result = app.deviceResult(widget.result.id) ?? widget.result;
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isBarcode = result.source == ScanSource.barcode;
    final scanLabel = isBarcode && result.status == ResultStatus.inconclusive;
    final productName = result.product.name ?? result.product.barcode;
    final verdict = statusPresentation(context, result.status);
    final people = Household.verdicts(result);
    String names(ResultStatus status) => [
      for (final item in people)
        if (item.status == status) item.person.alias,
    ].join(', ');
    final householdLine = people.isEmpty
        ? null
        : names(ResultStatus.danger).isNotEmpty
        ? l10n.format('notSafeFor', {'names': names(ResultStatus.danger)})
        : names(ResultStatus.caution).isNotEmpty
        ? l10n.format('checkFor', {'names': names(ResultStatus.caution)})
        : result.status == ResultStatus.noConflictDetected
        ? l10n.text('safeForAll')
        : null;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.text('resultTitle'))),
      body: SafeArea(
        top: false,
        child: ListView(
          key: ValueKey('result-${result.status.name}'),
          padding: AppTheme.pageInsets(context, top: 8),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: verdict.color,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(verdict.icon, color: verdict.onColor, size: 24),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.scanSource(result.source),
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: verdict.onColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text(
                    verdict.label,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      color: verdict.onColor,
                    ),
                  ),
                  if (householdLine != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      householdLine,
                      key: const ValueKey('household-verdict'),
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: verdict.onColor,
                      ),
                    ),
                  ],
                  if (productName != null) ...[
                    const SizedBox(height: 5),
                    Text(
                      productName,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: verdict.onColor,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (people.isNotEmpty) ...[
              const SizedBox(height: 24),
              Text(l10n.text('checkedFor'), style: theme.textTheme.titleLarge),
              const SizedBox(height: 8),
              for (final item in people) _PersonVerdictTile(verdict: item),
            ],
            if (!result.quality.isComplete) ...[
              const SizedBox(height: 12),
              Text(
                l10n.text('incompleteEvidence'),
                style: theme.textTheme.titleSmall,
              ),
            ],
            const SizedBox(height: 8),
            Text(
              l10n.text('disclaimer'),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            if (result.matches.isNotEmpty)
              Text(
                l10n.text('matchedRestrictions'),
                style: theme.textTheme.titleLarge,
              ),
            for (final matches in _groupMatches(result.matches)) ...[
              const SizedBox(height: 8),
              _MatchCard(
                matches: matches,
                owners: [
                  for (final person in Household.ownersOf(
                    result,
                    matches.first.restriction,
                  ))
                    person.alias,
                ],
              ),
            ],
            const SizedBox(height: 16),
            if (result.source == ScanSource.labelOcr &&
                result.evidence.isNotEmpty)
              ExpansionTile(
                initiallyExpanded: true,
                title: Text(
                  l10n.text('analyzedText'),
                  style: theme.textTheme.titleMedium,
                ),
                tilePadding: EdgeInsets.zero,
                shape: const Border(),
                collapsedShape: const Border(),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                childrenPadding: const EdgeInsets.only(bottom: 8),
                children: [
                  for (final section in EvidenceLocation.values)
                    if (result.evidence.any(
                      (item) => item.location == section,
                    )) ...[
                      Text(
                        l10n.text(
                          section == EvidenceLocation.mainIngredient
                              ? 'ingredients'
                              : 'traceStatement',
                        ),
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 4),
                      SelectableText(
                        result.evidence
                            .where((item) => item.location == section)
                            .map((item) => item.text)
                            .join(', '),
                      ),
                      const SizedBox(height: 12),
                    ],
                ],
              ),
            if (scanLabel) ...[
              FilledButton.icon(
                onPressed: () => context.pushReplacement('/scan/ingredients'),
                icon: const Icon(Icons.document_scanner_outlined),
                label: Text(l10n.text('scanLabel')),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => context.pushReplacement('/scan/barcode'),
                icon: const Icon(Icons.barcode_reader),
                label: Text(l10n.text('repeatScan')),
              ),
            ] else
              FilledButton.icon(
                onPressed: () => context.pushReplacement(
                  isBarcode ? '/scan/barcode' : '/scan/ingredients',
                ),
                icon: Icon(
                  isBarcode
                      ? Icons.barcode_reader
                      : Icons.document_scanner_outlined,
                ),
                label: Text(l10n.text('repeatScan')),
              ),
            const SizedBox(height: 8),
            if (app.canCheckLabel(result.id) || _checkingAi)
              OutlinedButton.icon(
                key: const ValueKey('check-label-with-ai'),
                onPressed: _checkingAi
                    ? null
                    : () => _checkLabel(app, result.id),
                icon: const Icon(Icons.auto_awesome_outlined),
                label: Text(
                  l10n.text(_checkingAi ? 'processing' : 'checkWithAi'),
                ),
              ),
            if (canReport && app.dependencies.accountService != null)
              OutlinedButton.icon(
                onPressed: () => _report(context, result),
                icon: const Icon(Icons.flag_outlined),
                label: Text(l10n.text('reportResult')),
              ),
            TextButton(
              onPressed: () => context.go('/home'),
              child: Text(l10n.text('home')),
            ),
            if (result.product.source == 'Open Food Facts')
              Text(
                l10n.text('productDataAttribution'),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _checkLabel(AppViewModel app, String id) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        scrollable: true,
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
    final l10n = context.l10n;
    var draft = '';
    final comment = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        scrollable: true,
        title: Text(l10n.text('reportResult')),
        content: TextField(
          onChanged: (value) => draft = value,
          maxLength: 1000,
          minLines: 2,
          maxLines: 4,
          decoration: InputDecoration(
            labelText: l10n.text('feedbackHint'),
            alignLabelWithHint: true,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(l10n.text('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, draft.trim()),
            child: Text(l10n.text('send')),
          ),
        ],
      ),
    );
    if (comment == null || !context.mounted) return;
    var message = 'feedbackSent';
    try {
      await app.dependencies.accountService!.sendFeedback(
        scanId: result.id,
        category: 'incorrect_result',
        comment: comment,
        locale: app.locale.languageCode,
      );
    } catch (_) {
      message = 'feedbackFailed';
    }
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.text(message))));
    }
  }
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
  const _MatchCard({required this.matches, this.owners = const []});
  final List<RestrictionMatch> matches;

  /// Who this restriction belongs to, for a household result.
  final List<String> owners;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final direct = matches.any(
      (match) =>
          match.evidence.location == EvidenceLocation.mainIngredient &&
          match.strength != MatchStrength.ambiguous,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(vertical: 6),
        leading: Icon(
          direct ? Icons.cancel_outlined : Icons.warning_amber_rounded,
        ),
        title: Text(
          l10n.restrictionName(matches.first.restriction),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (owners.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  l10n.format('concerns', {'names': owners.join(', ')}),
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ),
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
                  for (final evidence in _uniqueEvidence(
                    location,
                    uncertain,
                  )) ...[
                    Text('• ${_evidenceText(evidence, l10n)}'),
                    if (uncertain &&
                        evidence.sourceSpan != null &&
                        evidence.sourceSpan!.replaceAll(RegExp(r'\s+'), ' ') !=
                            evidence.text)
                      Text(
                        '${l10n.text("possibleReading")} · ${evidence.text}',
                      ),
                  ],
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
    if (original != null) return original;
    final canonicalId = evidence.canonicalId;
    return canonicalId == null
        ? evidence.text
        : l10n.ingredientName(canonicalId, evidence.text);
  }
}

/// One household member's outcome and what affected them.
class _PersonVerdictTile extends StatelessWidget {
  const _PersonVerdictTile({required this.verdict});

  final PersonVerdict verdict;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final found = {
      for (final match in verdict.matches)
        l10n.restrictionName(match.restriction),
    };
    final detail = found.isNotEmpty
        ? found.join(', ')
        : l10n.text(
            verdict.status == ResultStatus.noConflictDetected
                ? 'personNoConflict'
                : 'personInconclusive',
          );
    return DecoratedBox(
      key: ValueKey('person-verdict-${verdict.person.id}'),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PersonAvatar.checked(verdict.person),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    verdict.person.alias,
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    detail,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            StatusBadge(status: verdict.status),
          ],
        ),
      ),
    );
  }
}
