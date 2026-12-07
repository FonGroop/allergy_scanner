import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../domain/repositories/repositories.dart';
import '../../app_view_model.dart';
import '../../core/localization/app_localizations.dart';

class AccountUpgradeCard extends StatefulWidget {
  const AccountUpgradeCard({
    super.key,
    required this.viewModel,
    this.signingIn = false,
  });

  final AppViewModel viewModel;
  final bool signingIn;

  @override
  State<AccountUpgradeCard> createState() => _AccountUpgradeCardState();
}

class _AccountUpgradeCardState extends State<AccountUpgradeCard> {
  bool _busy = false;
  AppViewModel get viewModel => widget.viewModel;

  AuthRepository get _auth => viewModel.dependencies.authRepository;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final signingIn = widget.signingIn;
    final controls = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.text(signingIn ? 'yourAccount' : 'keepProfile'),
          style: signingIn
              ? theme.textTheme.headlineSmall
              : theme.textTheme.titleMedium,
        ),
        SizedBox(height: signingIn ? 20 : 16),
        FilledButton.icon(
          onPressed: _busy
              ? null
              : () => _emailDialog(
                  signingIn
                      ? _auth.createEmailPassword
                      : _auth.linkEmailPassword,
                  signingIn: false,
                ),
          icon: const Icon(Icons.mail_outline),
          label: Text(l10n.text('createWithEmail')),
        ),
        const SizedBox(height: 8),
        if (signingIn)
          TextButton(
            onPressed: _busy
                ? null
                : () =>
                      _emailDialog(_auth.signInEmailPassword, signingIn: true),
            child: Text(l10n.text('signInWithEmail')),
          )
        else
          TextButton(
            key: const ValueKey('guest-sign-in'),
            onPressed: _busy ? null : _guestEmailSignIn,
            child: Text(l10n.text('signInExisting')),
          ),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Divider(height: 1),
        ),
        OutlinedButton(
          onPressed: _busy
              ? null
              : () => signingIn
                    ? _run(context, _auth.signInGoogle)
                    : _link(context, _auth.linkGoogle, _auth.signInGoogle),
          child: Text(l10n.text('continueGoogle')),
        ),
        if (defaultTargetPlatform != TargetPlatform.android) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _busy
                ? null
                : () => signingIn
                      ? _run(context, _auth.signInApple)
                      : _link(context, _auth.linkApple, _auth.signInApple),
            icon: const Icon(Icons.apple),
            label: Text(l10n.text('continueApple')),
          ),
        ],
        if (signingIn) ...[
          const SizedBox(height: 16),
          TextButton(
            onPressed: _busy
                ? null
                : () => _run(context, () async {
                    await _auth.ensureAnonymousSession();
                  }),
            child: Text(l10n.text('continueGuest')),
          ),
        ],
      ],
    );
    if (signingIn) return controls;
    return Card(
      child: Padding(padding: const EdgeInsets.all(20), child: controls),
    );
  }

  Future<void> _run(
    BuildContext context,
    Future<void> Function() action, {
    bool switchesAccount = false,
  }) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
      if (context.mounted && !switchesAccount) {
        await _finish(context);
      }
    } catch (error) {
      if (context.mounted) _showError(context, error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showError(BuildContext context, Object error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          context.l10n.text(
            _authErrorKey(
              error,
              fallback: widget.signingIn ? 'signInFailed' : 'accountLinkFailed',
            ),
          ),
        ),
      ),
    );
  }

  /// Links a provider to the guest. If that provider account already exists,
  /// linking cannot succeed, so the guest may explicitly switch to it instead.
  Future<void> _link(
    BuildContext context,
    Future<void> Function() link,
    Future<void> Function() signIn,
  ) async {
    if (_busy) return;
    setState(() => _busy = true);
    Object? failure;
    try {
      await link();
    } catch (error) {
      failure = error;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (!context.mounted) return;
    if (failure == null) return _finish(context);
    final exists =
        failure is FirebaseAuthException &&
        {
          'credential-already-in-use',
          'email-already-in-use',
          'account-exists-with-different-credential',
        }.contains(failure.code);
    if (!exists) return _showError(context, failure);
    if (await _confirmSwitch(context, 'googleAccountExists') &&
        context.mounted) {
      await _run(
        context,
        () => viewModel.signInFromGuest(signIn),
        switchesAccount: true,
      );
    }
  }

  Future<void> _guestEmailSignIn() async {
    if (_busy || !await _confirmSwitch(context, null) || !mounted) return;
    await _emailDialog(
      (email, password) => viewModel.signInFromGuest(
        () => _auth.signInEmailPassword(email, password),
      ),
      signingIn: true,
      switchesAccount: true,
    );
  }

  Future<bool> _confirmSwitch(BuildContext context, String? leadKey) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        scrollable: true,
        title: Text(l10n.text('switchAccountTitle')),
        content: Text(
          [
            if (leadKey != null) l10n.text(leadKey),
            l10n.text('switchAccountBody'),
          ].join('\n\n'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.text('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.text('switchAccountConfirm')),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  Future<void> _finish(BuildContext context) async {
    if (widget.signingIn) {
      await viewModel.initialize();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.text('accountLinked'))),
      );
      viewModel.accountLinked();
    }
  }

  Future<void> _emailDialog(
    Future<void> Function(String, String) submit, {
    required bool signingIn,
    bool switchesAccount = false,
  }) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final completed = await showDialog<bool>(
        context: context,
        builder: (_) => _EmailAccountDialog(
          signingIn: signingIn,
          guest: !widget.signingIn,
          submit: submit,
          // Someone who cannot sign in can still reset the password.
          sendReset: signingIn
              ? (email) => _auth.sendPasswordReset(email: email)
              : null,
        ),
      );
      if (completed == true && mounted && !switchesAccount) {
        await _finish(context);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}

class _EmailAccountDialog extends StatefulWidget {
  const _EmailAccountDialog({
    required this.submit,
    required this.signingIn,
    required this.guest,
    this.sendReset,
  });
  final bool signingIn;
  final bool guest;
  final Future<void> Function(String, String) submit;

  /// Emails a password reset link to the typed address; null hides the link.
  final Future<void> Function(String email)? sendReset;

  @override
  State<_EmailAccountDialog> createState() => _EmailAccountDialogState();
}

class _EmailAccountDialogState extends State<_EmailAccountDialog> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _form = GlobalKey<FormState>();
  final _emailField = GlobalKey<FormFieldState<String>>();
  bool _busy = false;
  String? _errorKey;
  String? _resetSentTo;
  bool _showPassword = false;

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
      _resetSentTo = null;
    });
    try {
      await widget.submit(_email.text.trim(), _password.text);
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) {
        setState(
          () => _errorKey = _authErrorKey(
            error,
            fallback: widget.signingIn ? 'signInFailed' : 'createAccountFailed',
            guest: widget.guest && !widget.signingIn,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Sends the reset link to the typed email, checking only that field.
  Future<void> _sendReset() async {
    final sendReset = widget.sendReset;
    if (_busy || sendReset == null || !_emailField.currentState!.validate()) {
      return;
    }
    final email = _email.text.trim();
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _errorKey = null;
      _resetSentTo = null;
    });
    try {
      await sendReset(email);
      if (mounted) setState(() => _resetSentTo = email);
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      // The same answer whether or not the address has an account, so the
      // form never reveals who uses the app.
      if (error.code == 'user-not-found') {
        setState(() => _resetSentTo = email);
      } else {
        setState(
          () =>
              _errorKey = _authErrorKey(error, fallback: 'passwordResetFailed'),
        );
      }
    } catch (error) {
      if (mounted) {
        setState(
          () =>
              _errorKey = _authErrorKey(error, fallback: 'passwordResetFailed'),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final title = l10n.text(widget.signingIn ? 'signIn' : 'createAccount');
    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        scrollable: true,
        icon: CircleAvatar(
          radius: 28,
          backgroundColor: colors.primaryContainer,
          child: Icon(
            widget.signingIn
                ? Icons.lock_open_outlined
                : Icons.person_add_alt_1_outlined,
            color: colors.primary,
            size: 28,
          ),
        ),
        title: Text(title),
        content: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.text(
                  widget.signingIn ? 'signInHint' : 'createAccountHint',
                ),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 20),
              KeyedSubtree(
                key: const ValueKey('account-email'),
                child: TextFormField(
                  key: _emailField,
                  controller: _email,
                  enabled: !_busy,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autocorrect: false,
                  autofillHints: const [AutofillHints.email],
                  decoration: InputDecoration(
                    labelText: l10n.text('email'),
                    prefixIcon: const Icon(Icons.mail_outline),
                  ),
                  validator: (value) =>
                      RegExp(
                        r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                      ).hasMatch(value?.trim() ?? '')
                      ? null
                      : l10n.text('authInvalidEmail'),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const ValueKey('account-password'),
                controller: _password,
                enabled: !_busy,
                obscureText: !_showPassword,
                autocorrect: false,
                enableSuggestions: false,
                autofillHints: [
                  widget.signingIn
                      ? AutofillHints.password
                      : AutofillHints.newPassword,
                ],
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  labelText: l10n.text('password'),
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    tooltip: l10n.text(
                      _showPassword ? 'hidePassword' : 'showPassword',
                    ),
                    onPressed: _busy
                        ? null
                        : () => setState(() => _showPassword = !_showPassword),
                    icon: Icon(
                      _showPassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                    ),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return l10n.text('enterPassword');
                  }
                  return widget.signingIn || value.length >= 6
                      ? null
                      : l10n.text('authWeakPassword');
                },
              ),
              if (widget.sendReset != null) ...[
                const SizedBox(height: 8),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton(
                    key: const ValueKey('forgot-password'),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(40, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: _busy ? null : _sendReset,
                    child: Text(l10n.text('forgotPassword')),
                  ),
                ),
              ],
              if (_resetSentTo case final email?) ...[
                const SizedBox(height: 12),
                _DialogNotice(
                  key: const ValueKey('password-reset-sent'),
                  icon: Icons.mark_email_read_outlined,
                  color: colors.primary,
                  text: l10n.format('passwordResetSentAny', {'email': email}),
                ),
              ],
              if (_errorKey != null) ...[
                const SizedBox(height: 12),
                _DialogNotice(
                  icon: Icons.error_outline,
                  color: colors.error,
                  text: l10n.text(_errorKey!),
                ),
              ],
              if (_busy) ...[
                const SizedBox(height: 16),
                const LinearProgressIndicator(),
              ],
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _busy ? null : _submit,
                child: Text(title),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _busy
                    ? null
                    : () => Navigator.of(context).pop(false),
                child: Text(l10n.text('cancel')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A short success or error message inside a dialog, read out when shown.
class _DialogNotice extends StatelessWidget {
  const _DialogNotice({
    super.key,
    required this.icon,
    required this.color,
    required this.text,
  });

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: color),
            ),
          ),
        ],
      ),
    ),
  );
}

String _authErrorKey(
  Object error, {
  required String fallback,
  bool guest = false,
}) {
  if (error is UnsupportedError) return 'authUnavailable';
  if (error is! FirebaseAuthException) return fallback;
  return switch (error.code) {
    'invalid-email' => 'authInvalidEmail',
    'weak-password' => 'authWeakPassword',
    'email-already-in-use' =>
      guest ? 'emailAlreadyUsedGuest' : 'emailAlreadyUsed',
    'credential-already-in-use' ||
    'account-exists-with-different-credential' => 'authAlreadyUsed',
    'web-context-cancelled' ||
    'popup-closed-by-user' ||
    'canceled' => 'authCancelled',
    'operation-not-allowed' => 'authUnavailable',
    'network-request-failed' => 'networkUnavailable',
    'requires-recent-login' => 'authRecentLogin',
    'too-many-requests' => 'authTooManyRequests',
    _ => fallback,
  };
}
