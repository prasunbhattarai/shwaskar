import 'package:material_ui/material_ui.dart';

import '../app_controller.dart';
import '../data/api_client.dart';
import '../data/auth_repository.dart';
import '../theme/app_palette.dart';
import '../widgets/top_controls.dart';
import '../widgets/app_logo.dart';
import 'login_screen.dart';

class SessionEndedScreen extends StatefulWidget {
  const SessionEndedScreen({super.key});

  @override
  State<SessionEndedScreen> createState() => _SessionEndedScreenState();
}

class _SessionEndedScreenState extends State<SessionEndedScreen> {
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final app = AppScope.of(context);
    final s = app.strings;
    if (_busy) return;
    if (_password.text.isEmpty) {
      setState(() => _error = s.errEmptyFields);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    String? error;
    try {
      await app.login(app.session?.email ?? '', _password.text);
    } on AuthException catch (e) {
      error = loginError(s, e);
    } catch (_) {
      error = s.errServer;
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.strings;
    final theme = Theme.of(context);
    final elsewhere = app.sessionEnd == SessionEnd.elsewhere;
    return Overlay.wrap(
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(child: AppLogo(size: 64)),
                    const SizedBox(height: 16),
                    Text(
                      elsewhere ? s.elsewhereTitle : s.expiredTitle,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      elsewhere ? s.elsewhereBody : s.expiredBody,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: context.palette.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 24),
                    if (_error case final error?) ...[
                      StatusBanner(message: error),
                      const SizedBox(height: 16),
                    ],
                    TextField(
                      controller: _password,
                      enabled: !_busy,
                      obscureText: true,
                      autocorrect: false,
                      enableSuggestions: false,
                      onSubmitted: (_) => _submit(),
                      decoration: InputDecoration(
                        labelText:
                            '${s.password} (${app.session?.email ?? ''})',
                        prefixIcon: const Icon(Icons.lock_outline_rounded),
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _busy ? null : _submit,
                      child: Text(_busy ? s.loggingIn : s.useThisPhone),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _busy ? null : app.logout,
                      child: Text(s.logOutInstead),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
