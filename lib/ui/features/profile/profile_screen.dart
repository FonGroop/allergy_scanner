import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../domain/catalog/eu_allergen_catalog.dart';
import '../../../domain/models/allergy_models.dart';
import '../../app_view_model.dart';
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
  final List<String> _customAvoids = [];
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
        _customAvoids.add(restriction.displayName);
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
                  label: Text(allergen.displayName),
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
                    label: Text(item),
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
          (item) => item.toLowerCase() == value.toLowerCase(),
        )) {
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
                  title: const Text('Confirm the matching restriction'),
                  children: [
                    for (final candidate in candidates)
                      SimpleDialogOption(
                        onPressed: () =>
                            Navigator.pop(dialogContext, candidate),
                        child: Text(candidate.restriction.displayName),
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
            _customAvoids.add(selected.restriction.displayName);
          }
          _customController.clear();
        });
        return;
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(error.toString())));
        }
        return;
      }
    }
    setState(() {
      _customAvoids.add(value);
      _customController.clear();
    });
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final restrictions = [
      ..._selectedIds.map(EuAllergenCatalog.byId).whereType<Restriction>(),
      ..._customAvoids.map(
        (value) => Restriction(
          id: 'custom:${_normalize(value)}',
          displayName: value,
          kind: RestrictionKind.customAvoid,
          aliases: [value],
          exactMatchOnly: true,
        ),
      ),
    ];
    await context.read<AppViewModel>().saveProfile(
      SafetyProfile(
        subjectType: _subjectType,
        alias: _aliasController.text.trim(),
        restrictions: restrictions,
      ),
    );
    if (mounted) context.go('/home');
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
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 7,
                      runSpacing: 7,
                      children: [
                        for (final item in profile.restrictions)
                          Chip(label: Text(item.displayName)),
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
              _AccountUpgradeCard(viewModel: viewModel),
            const SizedBox(height: 16),
            Text(
              l10n.text('privacy'),
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            OutlinedButton.icon(
              onPressed: () async {
                final export = await viewModel.exportData();
                if (!context.mounted) return;
                await showDialog<void>(
                  context: context,
                  builder: (dialogContext) => AlertDialog(
                    title: Text(l10n.text('exportData')),
                    content: SizedBox(
                      width: 560,
                      child: SingleChildScrollView(
                        child: SelectableText(export),
                      ),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () async {
                          await Clipboard.setData(ClipboardData(text: export));
                          if (dialogContext.mounted) {
                            Navigator.pop(dialogContext);
                          }
                        },
                        child: Text(l10n.text('copyExport')),
                      ),
                    ],
                  ),
                );
              },
              icon: const Icon(Icons.download_outlined),
              label: Text(l10n.text('exportData')),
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
                        child: const Text('Cancel'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(dialogContext, true),
                        child: Text(l10n.text('delete')),
                      ),
                    ],
                  ),
                );
                if (confirmed != true || !context.mounted) return;
                await viewModel.deleteAllData();
                if (context.mounted) context.go('/profile-setup');
              },
              icon: const Icon(Icons.delete_outline),
              label: Text(l10n.text('deleteData')),
            ),
          ],
        ),
      ),
    );
  }
}

class _AccountUpgradeCard extends StatelessWidget {
  const _AccountUpgradeCard({required this.viewModel});

  final AppViewModel viewModel;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Keep this profile across devices',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          const Text(
            'Link the anonymous account. Existing profile and history stay attached.',
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () =>
                _run(context, viewModel.dependencies.authRepository.linkGoogle),
            icon: const Icon(Icons.g_mobiledata),
            label: const Text('Continue with Google'),
          ),
          OutlinedButton.icon(
            onPressed: () =>
                _run(context, viewModel.dependencies.authRepository.linkApple),
            icon: const Icon(Icons.apple),
            label: const Text('Continue with Apple'),
          ),
          TextButton(
            onPressed: () => _emailDialog(context),
            child: const Text('Use email and password'),
          ),
        ],
      ),
    ),
  );

  Future<void> _run(
    BuildContext context,
    Future<void> Function() action,
  ) async {
    try {
      await action();
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Account linked.')));
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }

  Future<void> _emailDialog(BuildContext context) async {
    final email = TextEditingController();
    final password = TextEditingController();
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Link email account'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: password,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Password'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Link'),
          ),
        ],
      ),
    );
    if (accepted == true && context.mounted) {
      await _run(
        context,
        () => viewModel.dependencies.authRepository.linkEmailPassword(
          email.text.trim(),
          password.text,
        ),
      );
    }
    email.dispose();
    password.dispose();
  }
}
