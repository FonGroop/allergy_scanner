import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

import '../../../data/repositories/auth_repositories.dart';
import '../../../data/services/restriction_resolver.dart';
import '../../../domain/catalog/eu_allergen_catalog.dart';
import '../../../domain/catalog/ingredient_vocabulary.dart';
import '../../../domain/models/allergy_models.dart';
import '../../../domain/use_cases/typo_matcher.dart';
import '../../app_view_model.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/person_avatar.dart';
import 'account_upgrade_card.dart';

class ProfileEditorScreen extends StatefulWidget {
  const ProfileEditorScreen({
    super.key,
    this.isOnboarding = false,
    this.memberId,
  });

  final bool isOnboarding;

  /// Null edits the account owner; [newMemberId] adds a household member.
  final String? memberId;

  static const newMemberId = 'new';

  @override
  State<ProfileEditorScreen> createState() => _ProfileEditorScreenState();
}

class _ProfileEditorScreenState extends State<ProfileEditorScreen> {
  late final TextEditingController _aliasController;
  final TextEditingController _customController = TextEditingController();
  final Set<String> _selectedIds = {};
  final List<Restriction> _customAvoids = [];
  ProfileSubjectType _subjectType = ProfileSubjectType.self;
  bool _saving = false;
  bool _resolvingIngredient = false;

  bool get _isMember => widget.memberId != null;
  String? _memberId;

  @override
  void initState() {
    super.initState();
    final app = context.read<AppViewModel>();
    final memberId = widget.memberId;
    final existing = memberId == null
        ? app.profile
        : memberId == ProfileEditorScreen.newMemberId
        ? null
        : app.member(memberId);
    _memberId = _isMember ? existing?.id : null;
    _aliasController = TextEditingController(text: existing?.alias ?? '');
    _subjectType =
        existing?.subjectType ??
        (_isMember ? ProfileSubjectType.child : ProfileSubjectType.self);
    for (final restriction in existing?.restrictions ?? const <Restriction>[]) {
      if (restriction.kind == RestrictionKind.euAllergen) {
        _selectedIds.add(restriction.id);
      } else {
        _customAvoids.add(restriction);
      }
    }
  }

  @override
  void dispose() {
    _aliasController.dispose();
    _customController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.text(
            !_isMember
                ? 'profileTitle'
                : _memberId == null
                ? 'newPerson'
                : 'editPerson',
          ),
        ),
        actions: [
          if (_memberId != null)
            IconButton(
              key: const ValueKey('remove-person'),
              tooltip: l10n.text('removePerson'),
              onPressed: _saving ? null : _remove,
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: ListView(
        padding: AppTheme.pageInsets(
          context,
          top: 12,
          bottom: 28 + MediaQuery.paddingOf(context).bottom,
        ),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          TextField(
            key: const ValueKey('profile-alias'),
            onChanged: (_) => setState(() {}),
            controller: _aliasController,
            maxLength: 32,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              labelText: l10n.text(_isMember ? 'personName' : 'yourName'),
              helperText: l10n.text('nameRequired'),
              counterText: '',
            ),
          ),
          if (_isMember) ...[
            const SizedBox(height: 20),
            Text(
              l10n.text('whoIsThis'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            SegmentedButton<ProfileSubjectType>(
              showSelectedIcon: false,
              expandedInsets: EdgeInsets.zero,
              segments: [
                ButtonSegment(
                  value: ProfileSubjectType.partner,
                  label: Text(l10n.text('partner')),
                ),
                ButtonSegment(
                  value: ProfileSubjectType.child,
                  label: Text(l10n.text('child')),
                ),
                ButtonSegment(
                  value: ProfileSubjectType.other,
                  label: Text(l10n.text('otherPerson')),
                ),
              ],
              selected: {_subjectType},
              onSelectionChanged: (value) =>
                  setState(() => _subjectType = value.first),
            ),
          ],
          const Divider(height: 32),
          Text(
            l10n.text('euAllergens'),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 4),
          Text(l10n.text('chooseAllergens')),
          const SizedBox(height: 6),
          Semantics(
            liveRegion: true,
            child: Text(
              '${l10n.text("selectedCount")} · ${_selectedIds.length}',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              final minimum = MediaQuery.textScalerOf(context).scale(150);
              final columns = (constraints.maxWidth / minimum).floor().clamp(
                1,
                3,
              );
              final width =
                  (constraints.maxWidth - (columns - 1) * 8) / columns;
              final colors = Theme.of(context).colorScheme;
              return Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final allergen in EuAllergenCatalog.all)
                    SizedBox(
                      width: width,
                      child: Material(
                        color: _selectedIds.contains(allergen.id)
                            ? colors.primaryContainer
                            : colors.surfaceContainerLow,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                          side: BorderSide(
                            color: _selectedIds.contains(allergen.id)
                                ? colors.primary
                                : colors.outlineVariant,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: CheckboxListTile(
                          key: ValueKey('allergen-${allergen.id}'),
                          controlAffinity: ListTileControlAffinity.leading,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 8,
                          ),
                          dense: true,
                          minTileHeight: 48,
                          title: Text(
                            l10n.restrictionName(allergen),
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          value: _selectedIds.contains(allergen.id),
                          onChanged: (selected) => setState(
                            () => selected == true
                                ? _selectedIds.add(allergen.id)
                                : _selectedIds.remove(allergen.id),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 24),
          Text(
            l10n.text('customAvoids'),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _customController,
                  readOnly: _saving || _resolvingIngredient,
                  onChanged: (_) => setState(() {}),
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _addCustom(),
                  decoration: InputDecoration(
                    labelText: l10n.text('customHint'),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                tooltip: l10n.text('add'),
                onPressed:
                    _saving ||
                        _resolvingIngredient ||
                        _customController.text.trim().isEmpty
                    ? null
                    : _addCustom,
                icon: Icon(
                  _resolvingIngredient ? Icons.hourglass_top : Icons.add,
                ),
              ),
            ],
          ),
          if (_customAvoids.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                for (final item in _customAvoids)
                  InputChip(
                    avatar: _isUnrecognized(item)
                        ? const Icon(Icons.text_fields)
                        : null,
                    tooltip: _isUnrecognized(item)
                        ? l10n.text('exactPhraseLegend')
                        : null,
                    label: Text(l10n.restrictionName(item)),
                    onDeleted: () => setState(() => _customAvoids.remove(item)),
                  ),
              ],
            ),
            if (_customAvoids.any(_isUnrecognized)) ...[
              const SizedBox(height: 6),
              Row(
                key: const ValueKey('exact-phrase-legend'),
                children: [
                  Icon(
                    Icons.text_fields,
                    size: 18,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      l10n.text('exactPhraseLegend'),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: AppTheme.pageInsets(context, top: 10, bottom: 10),
          child: FilledButton(
            key: const ValueKey('save-profile'),
            onPressed:
                _saving ||
                    _resolvingIngredient ||
                    _aliasController.text.trim().isEmpty ||
                    (_selectedIds.isEmpty &&
                        _customAvoids.isEmpty &&
                        _customController.text.trim().isEmpty)
                ? null
                : _save,
            child: Text(
              _saving
                  ? l10n.text('processing')
                  : l10n.text(_isMember ? 'savePerson' : 'saveProfile'),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _addCustom() async {
    final value = _customController.text.trim();
    if (value.isEmpty || _resolvingIngredient || _saving) return;
    if (_customAvoids.any(
      (item) =>
          normalizeIngredient(item.displayName) == normalizeIngredient(value),
    )) {
      setState(_customController.clear);
      return;
    }
    final known = IngredientVocabulary.byText(value);
    if (known != null) {
      _addResolved(known.restriction, canonical: true);
      return;
    }
    final resolver = context
        .read<AppViewModel>()
        .dependencies
        .restrictionResolver;
    final List<ResolvedRestriction> candidates;
    if (resolver == null) {
      candidates = [
        for (final term in TypoMatcher.suggestions(value))
          ResolvedRestriction(restriction: term.restriction, canonical: true),
        ResolvedRestriction(
          restriction: Restriction(
            id: 'custom:${_normalize(value)}',
            displayName: value,
            kind: RestrictionKind.customAvoid,
            aliases: [value],
            exactMatchOnly: true,
          ),
          canonical: false,
        ),
      ];
    } else {
      setState(() => _resolvingIngredient = true);
      try {
        candidates = await resolver.resolve(
          value,
          context.read<AppViewModel>().locale.languageCode,
        );
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(context.l10n.text('restrictionResolveFailed')),
            ),
          );
        }
        return;
      } finally {
        if (mounted) setState(() => _resolvingIngredient = false);
      }
    }
    if (!mounted) return;
    if (candidates.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.text('noIngredientFound'))),
      );
      return;
    }
    // Only a single recognized ingredient is added without asking; text we do
    // not recognize is confirmed, because it is matched as an exact phrase only.
    final selected = candidates.length == 1 && candidates.single.canonical
        ? candidates.single
        : await _confirmRestriction(value, candidates);
    if (selected == null || !mounted) return;
    _addResolved(selected.restriction, canonical: selected.canonical);
  }

  void _addResolved(Restriction restriction, {required bool canonical}) {
    setState(() {
      if (canonical && restriction.kind == RestrictionKind.euAllergen) {
        _selectedIds.add(restriction.id);
      } else {
        final id =
            IngredientVocabulary.forRestriction(restriction)?.id ??
            restriction.id;
        if (!_customAvoids.any(
          (item) =>
              (IngredientVocabulary.forRestriction(item)?.id ?? item.id) == id,
        )) {
          _customAvoids.add(restriction);
        }
      }
      _customController.clear();
    });
  }

  Future<ResolvedRestriction?> _confirmRestriction(
    String value,
    List<ResolvedRestriction> candidates,
  ) {
    final suggestions = candidates.where((item) => item.canonical).toList();
    final exact = candidates.where((item) => !item.canonical).firstOrNull;
    return showDialog<ResolvedRestriction>(
      context: context,
      builder: (dialogContext) {
        final l10n = dialogContext.l10n;
        return AlertDialog(
          key: const ValueKey('confirm-restriction'),
          title: Text(
            l10n.text(suggestions.isEmpty ? 'unknownIngredient' : 'didYouMean'),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final suggestion in suggestions)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.check_circle_outline),
                    title: Text(l10n.restrictionName(suggestion.restriction)),
                    onTap: () => Navigator.pop(dialogContext, suggestion),
                  ),
                if (exact != null) ...[
                  if (suggestions.isNotEmpty) const Divider(height: 24),
                  Text(l10n.format('exactPhraseOnly', {'name': value})),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(l10n.text('cancel')),
            ),
            if (exact != null)
              TextButton(
                key: const ValueKey('add-exact-phrase'),
                onPressed: () => Navigator.pop(dialogContext, exact),
                child: Text(l10n.text('addAnyway')),
              ),
          ],
        );
      },
    );
  }

  Future<void> _save() async {
    if (_saving || _resolvingIngredient) return;
    if (_customController.text.trim().isNotEmpty) {
      await _addCustom();
      if (!mounted || _customController.text.trim().isNotEmpty || _saving) {
        return;
      }
    }
    setState(() => _saving = true);
    final restrictions = [
      ..._selectedIds.map(EuAllergenCatalog.byId).whereType<Restriction>(),
      ..._customAvoids,
    ];
    final app = context.read<AppViewModel>();
    try {
      if (_isMember) {
        await app.saveMember(
          SafetyProfile(
            id: _memberId ?? '',
            subjectType: _subjectType,
            alias: _aliasController.text.trim(),
            restrictions: restrictions,
          ),
        );
        // Saving refreshes the router, which would restore a popped route;
        // show the household list with the change instead.
        if (mounted) context.go('/profile');
        return;
      }
      await app.saveProfile(
        SafetyProfile(
          subjectType: _subjectType,
          alias: _aliasController.text.trim(),
          restrictions: restrictions,
        ),
      );
      if (!mounted) return;
      // Setup continues to Home; an edit returns to the household list.
      context.go(widget.isOnboarding ? '/home' : '/profile');
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.l10n.text(
              error is StateError ? 'householdFull' : 'onlineChangeFailed',
            ),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _remove() async {
    final id = _memberId;
    if (id == null || _saving) return;
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        scrollable: true,
        title: Text(l10n.text('removePerson')),
        content: Text(
          l10n.format('confirmRemovePerson', {
            'name': _aliasController.text.trim(),
          }),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.text('cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.text('delete')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _saving = true);
    try {
      await context.read<AppViewModel>().deleteMember(id);
      if (mounted) context.go('/profile');
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.text('onlineChangeFailed'))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Text outside the vocabulary is found on labels only as that exact phrase.
  bool _isUnrecognized(Restriction item) =>
      IngredientVocabulary.forRestriction(item) == null;

  String _normalize(String value) =>
      value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9ąćęłńóśźż]+'), '-');
}

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _busy = false;
  bool _exporting = false;

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<AppViewModel>();
    final profile = viewModel.profile;
    if (profile == null) return const SizedBox.shrink();
    final l10n = context.l10n;
    final hosted = viewModel.dependencies.accountService != null;
    final deleteLabel = l10n.text(hosted ? 'deleteAccount' : 'deleteData');
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: AppTheme.pageInsets(context),
          children: [
            Text(
              l10n.text('profileTitle'),
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 16),
            Text(
              l10n.text('household'),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              l10n.text('householdHint'),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            for (final person in viewModel.household) ...[
              _PersonCard(
                person: person,
                owner: person.id == profile.id,
                onTap: () => context.push(
                  person.id == profile.id
                      ? '/profile/edit'
                      : '/profile/member/${person.id}',
                ),
              ),
              const SizedBox(height: 10),
            ],
            OutlinedButton.icon(
              key: const ValueKey('add-person'),
              onPressed: viewModel.canAddMember
                  ? () => context.push(
                      '/profile/member/${ProfileEditorScreen.newMemberId}',
                    )
                  : null,
              icon: const Icon(Icons.person_add_alt_1_outlined),
              label: Text(l10n.text('addPerson')),
            ),
            if (!viewModel.canAddMember) ...[
              const SizedBox(height: 6),
              Text(
                l10n.text('householdFull'),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 32),
            Text(
              l10n.text('language'),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            RadioGroup<String>(
              groupValue: viewModel.locale.languageCode,
              onChanged: (value) => viewModel.setLocale(Locale(value ?? 'pl')),
              child: const Column(
                children: [
                  RadioListTile(
                    value: 'pl',
                    title: Text('Polski'),
                    contentPadding: EdgeInsets.zero,
                  ),
                  RadioListTile(
                    value: 'en',
                    title: Text('English'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            if (viewModel.dependencies.authRepository is! LocalAuthRepository &&
                viewModel.dependencies.authRepository.isAnonymous) ...[
              AccountUpgradeCard(viewModel: viewModel),
              const SizedBox(height: 24),
            ] else if (!viewModel.dependencies.authRepository.isAnonymous) ...[
              OutlinedButton.icon(
                onPressed: _busy ? null : () => _signOut(viewModel),
                icon: const Icon(Icons.logout),
                label: Text(l10n.text('signOut')),
              ),
              const SizedBox(height: 24),
            ],
            Text(
              l10n.text('privacy'),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _busy || viewModel.dependencies.accountService == null
                  ? null
                  : () => _export(viewModel),
              icon: _exporting
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.download_outlined),
              label: Text(l10n.text('exportData')),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.error,
              ),
              onPressed: _busy
                  ? null
                  : () async {
                      final confirmed = await showDialog<bool>(
                        context: context,
                        builder: (dialogContext) => AlertDialog(
                          scrollable: true,
                          title: Text(deleteLabel),
                          content: Text(
                            l10n.text(
                              hosted ? 'confirmDelete' : 'confirmLocalDelete',
                            ),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () =>
                                  Navigator.pop(dialogContext, false),
                              child: Text(context.l10n.text('cancel')),
                            ),
                            FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: Theme.of(
                                  context,
                                ).colorScheme.error,
                                foregroundColor: Theme.of(
                                  context,
                                ).colorScheme.onError,
                              ),
                              onPressed: () =>
                                  Navigator.pop(dialogContext, true),
                              child: Text(l10n.text('delete')),
                            ),
                          ],
                        ),
                      );
                      if (confirmed != true || !context.mounted) return;
                      setState(() => _busy = true);
                      try {
                        await viewModel.deleteAllData();
                        if (context.mounted) context.go('/profile-setup');
                      } catch (_) {
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(l10n.text('deleteFailed'))),
                        );
                      } finally {
                        if (mounted) setState(() => _busy = false);
                      }
                    },
              icon: const Icon(Icons.delete_outline),
              label: Text(deleteLabel),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _signOut(AppViewModel app) async {
    setState(() => _busy = true);
    try {
      await app.signOut();
    } catch (_) {
      if (mounted) _message('signOutFailed');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _message(String key) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(context.l10n.text(key))));
  }

  Future<void> _export(AppViewModel app) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _exporting = true;
    });
    final owner = app.deviceOwner;
    try {
      final data = await app.exportData();
      if (!mounted || !app.isCurrentDeviceOwner(owner)) return;
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        const channel = MethodChannel('allergy_scanner/account_export');
        final saved = await channel.invokeMethod<bool>('saveJson', data);
        if (saved == true && mounted) _message('exportSaved');
      } else if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
        final directory = await getApplicationDocumentsDirectory();
        if (!mounted || !app.isCurrentDeviceOwner(owner)) return;
        final file = File(
          '${directory.path}/allergy-scanner-${DateTime.now().millisecondsSinceEpoch}.json',
        );
        await file.writeAsString(data, flush: true);
        if (mounted) _message('exportSavedIos');
      } else {
        setState(() => _exporting = false);
        final l10n = context.l10n;
        await showDialog<void>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(l10n.text('exportData')),
            content: SingleChildScrollView(child: SelectableText(data)),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: Text(l10n.text('cancel')),
              ),
              FilledButton(
                onPressed: () async {
                  if (app.isCurrentDeviceOwner(owner)) {
                    await Clipboard.setData(ClipboardData(text: data));
                  }
                  if (dialogContext.mounted) Navigator.pop(dialogContext);
                },
                child: Text(l10n.text('copyExport')),
              ),
            ],
          ),
        );
      }
    } catch (_) {
      if (mounted && app.isCurrentDeviceOwner(owner)) _message('exportFailed');
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _exporting = false;
        });
      }
    }
  }
}

/// One household member: who they are and what they avoid.
class _PersonCard extends StatelessWidget {
  const _PersonCard({
    required this.person,
    required this.owner,
    required this.onTap,
  });

  final SafetyProfile person;
  final bool owner;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final names = person.restrictions.map(l10n.restrictionName).toList();
    return Material(
      color: owner ? colors.primaryContainer : colors.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: owner
            ? BorderSide.none
            : BorderSide(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('person-${person.id}'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PersonAvatar.of(person, radius: 22),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(person.alias, style: theme.textTheme.titleMedium),
                        _RelationTag(
                          label: l10n.relation(
                            person.subjectType,
                            owner: owner,
                          ),
                          strong: owner,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      names.isEmpty
                          ? l10n.text('noAllergensSelected')
                          : names.join(' · '),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Icon(Icons.chevron_right),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RelationTag extends StatelessWidget {
  const _RelationTag({required this.label, required this.strong});

  final String label;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: strong ? colors.primary : colors.surfaceContainer,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: strong ? colors.onPrimary : colors.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
