import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../domain/catalog/eu_allergen_catalog.dart';
import '../../../domain/catalog/ingredient_vocabulary.dart';
import '../../../domain/models/allergy_models.dart';
import '../../app_view_model.dart';
import 'account_upgrade_card.dart';
import '../../core/localization/app_localizations.dart';

class ProfileEditorScreen extends StatefulWidget {
  const ProfileEditorScreen({super.key, this.isOnboarding = false});

  final bool isOnboarding;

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

  @override
  void initState() {
    super.initState();
    final existing = context.read<AppViewModel>().profile;
    _aliasController = TextEditingController(text: existing?.alias ?? '');
    _subjectType = existing?.subjectType ?? ProfileSubjectType.self;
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
      appBar: AppBar(title: Text(l10n.text('profileTitle'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          SegmentedButton<ProfileSubjectType>(
            segments: [
              ButtonSegment(
                value: ProfileSubjectType.self,
                label: Text(l10n.text('self')),
                icon: const Icon(Icons.person_outline),
              ),
              ButtonSegment(
                value: ProfileSubjectType.child,
                label: Text(l10n.text('child')),
                icon: const Icon(Icons.child_care),
              ),
            ],
            selected: {_subjectType},
            onSelectionChanged: (value) =>
                setState(() => _subjectType = value.first),
          ),
          const SizedBox(height: 20),
          TextField(
            key: const ValueKey('profile-alias'),
            onChanged: (_) => setState(() {}),
            controller: _aliasController,
            maxLength: 32,
            decoration: InputDecoration(
              labelText: l10n.text('alias'),
              hintText: l10n.text('aliasHint'),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            l10n.text('euAllergens'),
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final allergen in EuAllergenCatalog.all)
                FilterChip(
                  key: ValueKey('allergen-${allergen.id}'),
                  label: Text(l10n.restrictionName(allergen)),
                  selected: _selectedIds.contains(allergen.id),
                  onSelected: (selected) => setState(
                    () => selected
                        ? _selectedIds.add(allergen.id)
                        : _selectedIds.remove(allergen.id),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            l10n.text('customAvoids'),
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          Text(
            l10n.text('customAvoidHelp'),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _customController,
                  decoration: InputDecoration(
                    hintText: l10n.text('customHint'),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                tooltip: l10n.text('add'),
                onPressed: _addCustom,
                icon: const Icon(Icons.add),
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
                    label: Text(l10n.restrictionName(item)),
                    onDeleted: () => setState(() => _customAvoids.remove(item)),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 28),
          FilledButton(
            key: const ValueKey('save-profile'),
            onPressed:
                _saving ||
                    _aliasController.text.trim().isEmpty ||
                    (_selectedIds.isEmpty && _customAvoids.isEmpty)
                ? null
                : _save,
            child: Text(
              _saving ? l10n.text('processing') : l10n.text('saveProfile'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _addCustom() async {
    final value = _customController.text.trim();
    if (value.isEmpty ||
        _customAvoids.any(
          (item) =>
              normalizeIngredient(item.displayName) ==
              normalizeIngredient(value),
        )) {
      return;
    }
    final known = IngredientVocabulary.byText(value);
    if (known != null) {
      setState(() {
        if (known.kind == RestrictionKind.euAllergen) {
          _selectedIds.add(known.id);
        } else if (!_customAvoids.any(
          (item) => IngredientVocabulary.forRestriction(item)?.id == known.id,
        )) {
          _customAvoids.add(known.restriction);
        }
        _customController.clear();
      });
      return;
    }
    final resolver = context
        .read<AppViewModel>()
        .dependencies
        .restrictionResolver;
    if (resolver != null) {
      try {
        final candidates = await resolver.resolve(
          value,
          context.read<AppViewModel>().locale.languageCode,
        );
        if (!mounted || candidates.isEmpty) return;
        final selected = candidates.length == 1
            ? candidates.first
            : await showDialog(
                context: context,
                builder: (dialogContext) => SimpleDialog(
                  title: Text(context.l10n.text('confirmRestriction')),
                  children: [
                    for (final candidate in candidates)
                      SimpleDialogOption(
                        onPressed: () =>
                            Navigator.pop(dialogContext, candidate),
                        child: Text(
                          context.l10n.restrictionName(candidate.restriction),
                        ),
                      ),
                  ],
                ),
              );
        if (selected == null || !mounted) return;
        setState(() {
          if (selected.canonical &&
              selected.restriction.kind == RestrictionKind.euAllergen) {
            _selectedIds.add(selected.restriction.id);
          } else {
            if (!_customAvoids.any(
              (item) => item.id == selected.restriction.id,
            )) {
              _customAvoids.add(selected.restriction);
            }
          }
          _customController.clear();
        });
        return;
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(context.l10n.text('restrictionResolveFailed')),
            ),
          );
        }
        return;
      }
    }
    setState(() {
      _customAvoids.add(
        Restriction(
          id: 'custom:${_normalize(value)}',
          displayName: value,
          kind: RestrictionKind.customAvoid,
          aliases: [value],
          exactMatchOnly: true,
        ),
      );
      _customController.clear();
    });
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final restrictions = [
      ..._selectedIds.map(EuAllergenCatalog.byId).whereType<Restriction>(),
      ..._customAvoids,
    ];
    try {
      await context.read<AppViewModel>().saveProfile(
        SafetyProfile(
          subjectType: _subjectType,
          alias: _aliasController.text.trim(),
          restrictions: restrictions,
        ),
      );
      if (mounted) context.go('/home');
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.text('onlineChangeFailed'))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _normalize(String value) =>
      value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9ąćęłńóśźż]+'), '-');
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<AppViewModel>();
    final profile = viewModel.profile!;
    final l10n = context.l10n;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              l10n.text('profileTitle'),
              style: Theme.of(
                context,
              ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.alias,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      profile.subjectType == ProfileSubjectType.child
                          ? l10n.text('child')
                          : l10n.text('self'),
                    ),
                    if (viewModel.profileSavedAt case final savedAt?)
                      Text(
                        '${l10n.text('savedProfile')} · '
                        '${MaterialLocalizations.of(context).formatShortDate(savedAt.toLocal())}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 7,
                      runSpacing: 7,
                      children: [
                        for (final item in profile.restrictions)
                          Chip(label: Text(l10n.restrictionName(item))),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => context.push('/profile/edit'),
              icon: const Icon(Icons.edit_outlined),
              label: Text(l10n.text('editProfile')),
            ),
            const SizedBox(height: 24),
            Text(
              l10n.text('language'),
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            RadioGroup<String>(
              groupValue: viewModel.locale.languageCode,
              onChanged: (value) => viewModel.setLocale(Locale(value ?? 'pl')),
              child: const Column(
                children: [
                  RadioListTile(value: 'pl', title: Text('Polski')),
                  RadioListTile(value: 'en', title: Text('English')),
                ],
              ),
            ),
            const SizedBox(height: 24),
            if (viewModel.dependencies.authRepository.isAnonymous)
              AccountUpgradeCard(viewModel: viewModel),
            const SizedBox(height: 16),
            Text(
              l10n.text('privacy'),
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            OutlinedButton.icon(
              onPressed: () =>
                  _export(context, 'exportData', viewModel.exportData),
              icon: const Icon(Icons.download_outlined),
              label: Text(l10n.text('exportData')),
            ),
            if (viewModel.hasDeviceHistory)
              OutlinedButton.icon(
                onPressed: () => _export(
                  context,
                  'exportDeviceData',
                  viewModel.exportDeviceData,
                ),
                icon: const Icon(Icons.download_outlined),
                label: Text(l10n.text('exportDeviceData')),
              ),
            TextButton.icon(
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.error,
              ),
              onPressed: () async {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (dialogContext) => AlertDialog(
                    title: Text(l10n.text('confirmDelete')),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(dialogContext, false),
                        child: Text(context.l10n.text('cancel')),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(dialogContext, true),
                        child: Text(l10n.text('delete')),
                      ),
                    ],
                  ),
                );
                if (confirmed != true || !context.mounted) return;
                try {
                  await viewModel.deleteAllData();
                  if (context.mounted) context.go('/profile-setup');
                } catch (_) {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(l10n.text('deleteFailed'))),
                  );
                }
              },
              icon: const Icon(Icons.delete_outline),
              label: Text(l10n.text('deleteData')),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _export(
    BuildContext context,
    String title,
    Future<String> Function() load,
  ) async {
    final l10n = context.l10n;
    final app = context.read<AppViewModel>();
    final owner = app.deviceOwner;
    final String export;
    try {
      export = await load();
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.text('exportFailed'))));
      return;
    }
    if (!context.mounted || !app.isCurrentDeviceOwner(owner)) return;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.text(title)),
        content: SizedBox(
          width: 560,
          child: SingleChildScrollView(child: SelectableText(export)),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              if (app.isCurrentDeviceOwner(owner)) {
                await Clipboard.setData(ClipboardData(text: export));
              }
              if (dialogContext.mounted) Navigator.pop(dialogContext);
            },
            child: Text(l10n.text('copyExport')),
          ),
        ],
      ),
    );
  }
}
