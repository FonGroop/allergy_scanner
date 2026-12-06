import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../data/repositories/auth_repositories.dart';
import '../../../domain/repositories/repositories.dart';
import '../../app_view_model.dart';
import '../../core/localization/app_localizations.dart';
import 'account_upgrade_card.dart';

/// Who is signed in, how, and the account actions that fit that sign-in.
class AccountSection extends StatefulWidget {
  const AccountSection({
    super.key,
    required this.viewModel,
    required this.busy,
    required this.onSignOut,
  });

  final AppViewModel viewModel;
  final bool busy;
  final VoidCallback onSignOut;

  @override
  State<AccountSection> createState() => _AccountSectionState();
}

class _AccountSectionState extends State<AccountSection> {
  bool _sendingReset = false;

  AuthRepository get _auth => widget.viewModel.dependencies.authRepository;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final guest = _auth.isAnonymous;
    final account = _auth.account;
    final email = account.email;
    final name = account.displayName?.trim();
    final title = guest
        ? l10n.text('guestAccount')
        : (name?.isNotEmpty ?? false)
        ? name!
        : email ?? l10n.text('yourAccount');
    final created = account.createdAt;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.text('account'), style: theme.textTheme.titleLarge),
        const SizedBox(height: 12),
        Card(
          key: const ValueKey('account-card'),
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: theme.colorScheme.primaryContainer,
                      foregroundColor: theme.colorScheme.onPrimaryContainer,
                      child: Icon(
                        guest ? Icons.person_outline : Icons.verified_user,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: theme.textTheme.titleMedium),
                          if (!guest && email != null && title != email)
                            SelectableText(
                              email,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (guest)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      l10n.text(
                        _auth is LocalAuthRepository
                            ? 'localGuestHint'
                            : 'guestAccountHint',
                      ),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  )
                else ...[
                  if (account.methods.isNotEmpty)
                    _Detail(
                      label: l10n.text('signInMethod'),
                      value: [
                        for (final method in SignInMethod.values)
                          if (account.methods.contains(method))
                            l10n.text(switch (method) {
                              SignInMethod.email => 'methodEmail',
                              SignInMethod.google => 'methodGoogle',
                              SignInMethod.apple => 'methodApple',
                            }),
                      ].join(', '),
                    ),
                  if (created != null)
                    _Detail(
                      label: l10n.text('memberSince'),
                      value: DateFormat.yMMMd(
                        Localizations.localeOf(context).toLanguageTag(),
                      ).format(created.toLocal()),
                    ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 8,
                    children: [
                      if (account.methods.contains(SignInMethod.email) &&
                          email != null)
                        TextButton.icon(
                          key: const ValueKey('change-password'),
                          onPressed: widget.busy || _sendingReset
                              ? null
                              : () => _sendPasswordReset(email),
                          icon: const Icon(Icons.password),
                          label: Text(l10n.text('changePassword')),
                        ),
                      TextButton.icon(
                        onPressed: widget.busy ? null : widget.onSignOut,
                        icon: const Icon(Icons.logout),
                        label: Text(l10n.text('signOut')),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
        if (guest && _auth is! LocalAuthRepository) ...[
          const SizedBox(height: 12),
          AccountUpgradeCard(viewModel: widget.viewModel),
        ],
      ],
    );
  }

  Future<void> _sendPasswordReset(String email) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.text('changePassword')),
        content: Text(l10n.format('passwordResetConfirm', {'email': email})),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.text('cancel')),
          ),
          FilledButton(
            key: const ValueKey('send-password-reset'),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.text('send')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _sendingReset = true);
    var message = l10n.format('passwordResetSent', {'email': email});
    try {
      await _auth.sendPasswordReset();
    } catch (_) {
      message = l10n.text('passwordResetFailed');
    } finally {
      if (mounted) setState(() => _sendingReset = false);
    }
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }
}

class _Detail extends StatelessWidget {
  const _Detail({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: SelectableText(value, style: theme.textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}
