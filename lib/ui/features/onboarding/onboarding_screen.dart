import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app_view_model.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/brand_wordmark.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  bool _adult = false;
  bool _health = false;
  bool _guardian = false;
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: AppTheme.pageInsets(context, top: 28, maxWidth: 520),
          children: [
            const BrandWordmark(),
            const SizedBox(height: 28),
            Text(
              l10n.text('onboardingTitle'),
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 20),
            CheckboxListTile(
              controlAffinity: ListTileControlAffinity.leading,
              key: const ValueKey('adult-consent'),
              contentPadding: EdgeInsets.zero,
              value: _adult,
              onChanged: (value) => setState(() => _adult = value ?? false),
              title: Text(l10n.text('adultConsent')),
            ),
            CheckboxListTile(
              controlAffinity: ListTileControlAffinity.leading,
              key: const ValueKey('health-data-consent'),
              contentPadding: EdgeInsets.zero,
              value: _health,
              onChanged: (value) => setState(() => _health = value ?? false),
              title: Text(l10n.text('healthConsent')),
            ),
            const Divider(height: 24),
            Text(
              l10n.text('optionalGuardian'),
              style: Theme.of(context).textTheme.titleSmall,
            ),
            CheckboxListTile(
              controlAffinity: ListTileControlAffinity.leading,
              key: const ValueKey('guardian-declaration'),
              contentPadding: EdgeInsets.zero,
              value: _guardian,
              onChanged: (value) => setState(() => _guardian = value ?? false),
              title: Text(l10n.text('guardianConsent')),
            ),
            const SizedBox(height: 24),
            FilledButton(
              key: const ValueKey('continue-onboarding'),
              onPressed: !_adult || !_health || _saving
                  ? null
                  : () async {
                      setState(() => _saving = true);
                      try {
                        await context.read<AppViewModel>().acceptConsent(
                          guardianConfirmed: _guardian,
                        );
                        if (context.mounted) context.go('/profile-setup');
                      } catch (_) {
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(l10n.text('onlineChangeFailed')),
                          ),
                        );
                      } finally {
                        if (mounted) setState(() => _saving = false);
                      }
                    },
              child: Text(
                _saving
                    ? l10n.text('processing')
                    : l10n.text('chooseIngredients'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
