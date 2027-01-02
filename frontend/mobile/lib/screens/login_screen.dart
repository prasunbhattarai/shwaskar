import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../app_controller.dart';
import '../data/auth_repository.dart';
import '../l10n/strings.dart';
import '../theme/app_palette.dart';
import '../widgets/app_card.dart';
import '../widgets/app_logo.dart';
import '../widgets/top_controls.dart';
import '../widgets/workspace_heading.dart';

String loginError(S s, AuthException e) => switch (e.failure) {
  AuthFailure.wrongCredentials => s.errWrongCredentials,
  AuthFailure.lockedOut => s.errLockedOut(e.retryInMinutes),
  AuthFailure.deactivated => s.errDeactivated,
  AuthFailure.unreachable => s.errUnreachable,
  AuthFailure.wrongRole => s.errWrongRole,
};

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _passwordFocus = FocusNode();

  bool _obscure = true;
  bool _busy = false;

  String Function(S)? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final app = AppScope.of(context);
    final email = _email.text.trim();
    final password = _password.text;
    if (email.isEmpty || password.isEmpty) {
      setState(() => _error = (s) => s.errEmptyFields);
      return;
    }

    if (!isEmail(email)) {
      setState(() => _error = (s) => s.errInvalidEmail);
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await app.login(email, password);
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = (s) => loginError(s, e);
      });
    } catch (_) {
      if (mounted) setState(() => _error = (s) => s.errServer);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showForgotPassword(S s) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(Icons.lock_reset_rounded, color: ctx.palette.primary),
        title: Text(s.forgotPassword),
        content: Text(s.forgotPasswordHelp),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(s.ok),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context).strings;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 760;
              final banner = WorkspaceHeading(
                top: const Padding(
                  padding: EdgeInsets.only(top: 14, bottom: 14),
                  child: AppLogo(size: 40, showContainer: true),
                ),
                title: s.appName,
                description: s.tagline,
              );
              final form = AppPanel(
                icon: Icons.lock_outline_rounded,
                title: s.loginHeadline,
                subtitle: s.accountsByAdmin,
                trailing: const ConnectionChip(compact: true),
                child: _form(s),
              );
              return SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight - 32,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: wide ? 920 : 440),
                      child: wide
                          ? Row(
                              children: [
                                Expanded(child: banner),
                                const SizedBox(width: 16),
                                Expanded(child: form),
                              ],
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                banner,
                                const SizedBox(height: 12),
                                form,
                              ],
                            ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _form(S s) {
    final theme = Theme.of(context);
    final error = _error;

    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(text, style: theme.textTheme.labelMedium),
    );

    return AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (error != null) ...[
            StatusBanner(message: error(s)),
            const SizedBox(height: 16),
          ],
          label(s.email),
          TextField(
            controller: _email,
            enabled: !_busy,
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            enableSuggestions: false,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.username, AutofillHints.email],
            onSubmitted: (_) => _passwordFocus.requestFocus(),
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.mail_outline_rounded),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            children: [
              label(s.password),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: InkWell(
                  onTap: _busy ? null : () => _showForgotPassword(s),
                  borderRadius: BorderRadius.circular(6),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 2,
                    ),
                    child: Text(
                      s.forgotPassword,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: context.palette.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          TextField(
            controller: _password,
            focusNode: _passwordFocus,
            enabled: !_busy,
            obscureText: _obscure,
            autocorrect: false,
            enableSuggestions: false,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.password],
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.lock_outline_rounded),
              suffixIcon: IconButton(
                onPressed: () => setState(() => _obscure = !_obscure),
                tooltip: _obscure ? s.showPassword : s.hidePassword,
                icon: Icon(
                  _obscure
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          _LoginButton(
            busy: _busy,
            label: s.logIn,
            busyLabel: s.loggingIn,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}

class _LoginButton extends StatelessWidget {
  const _LoginButton({
    required this.busy,
    required this.label,
    required this.busyLabel,
    required this.onPressed,
  });

  final bool busy;
  final String label;
  final String busyLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return FilledButton(
      onPressed: busy ? null : onPressed,
      style: FilledButton.styleFrom(
        disabledBackgroundColor: p.primary.withValues(alpha: 0.7),
        disabledForegroundColor: p.onPrimary,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (busy) ...[
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: p.onPrimary,
              ),
            ),
            const SizedBox(width: 12),
          ],
          Flexible(child: Text(busy ? busyLabel : label)),
        ],
      ),
    );
  }
}
