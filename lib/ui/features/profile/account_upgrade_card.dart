import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../app_view_model.dart';
import '../../core/localization/app_localizations.dart';

class AccountUpgradeCard extends StatefulWidget {
  const AccountUpgradeCard({super.key, required this.viewModel});

  final AppViewModel viewModel;

  @override
  State<AccountUpgradeCard> createState() => _AccountUpgradeCardState();
}

class _AccountUpgradeCardState extends State<AccountUpgradeCard> {
  bool _busy = false;
  AppViewModel get viewModel => widget.viewModel;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            context.l10n.text('keepProfile'),
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(context.l10n.text('linkAccountBody')),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _busy
                ? null
                : () => _run(
                    context,
                    viewModel.dependencies.authRepository.linkGoogle,
                  ),
            icon: const Icon(Icons.g_mobiledata),
            label: Text(context.l10n.text('continueGoogle')),
          ),
          OutlinedButton.icon(
            onPressed: _busy
                ? null
                : () => _run(
                    context,
                    viewModel.dependencies.authRepository.linkApple,
                  ),
            icon: const Icon(Icons.apple),
            label: Text(context.l10n.text('continueApple')),
          ),
          TextButton(
            onPressed: _busy ? null : () => _emailDialog(context),
            child: Text(context.l10n.text('useEmailPassword')),
          ),
        ],
      ),
    ),
  );

  Future<void> _run(
    BuildContext context,
    Future<void> Function() action,
  ) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.text('accountLinked'))),
        );
        viewModel.accountLinked();
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.text(_authErrorKey(error)))),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _emailDialog(BuildContext context) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final linked = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _EmailAccountDialog(
          link: viewModel.dependencies.authRepository.linkEmailPassword,
        ),
      );
      if (linked == true && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.text('accountLinked'))),
        );
        viewModel.accountLinked();
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}

class _EmailAccountDialog extends StatefulWidget {
  const _EmailAccountDialog({required this.link});
  final Future<void> Function(String, String) link;

  @override
  State<_EmailAccountDialog> createState() => _EmailAccountDialogState();
}

class _EmailAccountDialogState extends State<_EmailAccountDialog> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _form = GlobalKey<FormState>();
  bool _busy = false;
  String? _errorKey;

  @override
  void dispose() {
    // Keep controllers alive for the entire dialog route exit animation.
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _errorKey = null;
    });
    try {
      await widget.link(_email.text.trim(), _password.text);
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) setState(() => _errorKey = _authErrorKey(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        title: Text(l10n.text('linkEmailAccount')),
        content: SingleChildScrollView(
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  key: const ValueKey('account-email'),
                  controller: _email,
                  enabled: !_busy,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autocorrect: false,
                  autofillHints: const [AutofillHints.email],
                  decoration: InputDecoration(labelText: l10n.text('email')),
                  validator: (value) =>
                      RegExp(
                        r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                      ).hasMatch(value?.trim() ?? '')
                      ? null
                      : l10n.text('authInvalidEmail'),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  key: const ValueKey('account-password'),
                  controller: _password,
                  enabled: !_busy,
                  obscureText: true,
                  autocorrect: false,
                  enableSuggestions: false,
                  autofillHints: const [AutofillHints.newPassword],
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(),
                  decoration: InputDecoration(labelText: l10n.text('password')),
                  validator: (value) => (value?.length ?? 0) >= 6
                      ? null
                      : l10n.text('authWeakPassword'),
                ),
                if (_errorKey != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    l10n.text(_errorKey!),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
                if (_busy) ...[
                  const SizedBox(height: 16),
                  const LinearProgressIndicator(),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _busy ? null : () => Navigator.of(context).pop(false),
            child: Text(l10n.text('cancel')),
          ),
          FilledButton(
            onPressed: _busy ? null : _submit,
            child: Text(l10n.text('link')),
          ),
        ],
      ),
    );
  }
}

String _authErrorKey(Object error) {
  if (error is UnsupportedError) return 'authUnavailable';
  if (error is! FirebaseAuthException) return 'accountLinkFailed';
  return switch (error.code) {
    'invalid-email' => 'authInvalidEmail',
    'weak-password' => 'authWeakPassword',
    'email-already-in-use' ||
    'credential-already-in-use' ||
    'account-exists-with-different-credential' => 'authAlreadyUsed',
    'web-context-cancelled' ||
    'popup-closed-by-user' ||
    'canceled' => 'authCancelled',
    'operation-not-allowed' => 'authUnavailable',
    'network-request-failed' => 'networkUnavailable',
    'requires-recent-login' => 'authRecentLogin',
    'too-many-requests' => 'authTooManyRequests',
    _ => 'accountLinkFailed',
  };
}
