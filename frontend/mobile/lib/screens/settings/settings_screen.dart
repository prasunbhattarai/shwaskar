import 'package:material_ui/material_ui.dart';

import '../../app_controller.dart';
import '../../data/api_client.dart';
import '../../theme/app_palette.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_card.dart';
import '../lock_screen.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/layout.dart';
import '../../widgets/top_controls.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  Future<void> _enableAppLock() async {
    final app = AppScope.of(context);
    final s = app.strings;
    final first = await _askPin(s.setPinTitle);
    if (first == null || !mounted) return;
    final second = await _askPin(s.confirmPinTitle);
    if (second == null || !mounted) return;
    if (first != second) {
      showMessage(context, s.pinMismatch);
      return;
    }
    await app.enableAppLock(first);
    if (!mounted) return;
    showMessage(context, s.appLockEnabled);
  }

  Future<String?> _askPin(String title) {
    final s = AppScope.of(context).strings;
    var pin = '';
    return showDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(title),
          content: SizedBox(
            width: 320,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                PinDots(filled: pin.length),
                const SizedBox(height: 16),
                PinPad(
                  onDigit: (d) {
                    if (pin.length >= pinLength) return;
                    setDialogState(() => pin += d);
                    if (pin.length == pinLength) {
                      Navigator.of(dialogContext).pop(pin);
                    }
                  },
                  onDelete: () => setDialogState(() {
                    if (pin.isNotEmpty) pin = pin.substring(0, pin.length - 1);
                  }),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(s.cancel),
            ),
          ],
        ),
      ),
    );
  }

  void _showLanguageDialog() {
    final s = AppScope.of(context).strings;
    final p = context.palette;
    final theme = Theme.of(context);

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(s.languageTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ListTile(
                leading: Icon(Icons.radio_button_checked, color: p.primary),
                title: const Text('English'),
                onTap: () => Navigator.of(dialogContext).pop(),
              ),
              ListTile(
                leading: Icon(
                  Icons.radio_button_unchecked,
                  color: p.borderInput,
                ),
                title: const Text('नेपाली (Nepali)'),
                subtitle: Text(
                  s.nepaliComingSoon,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: p.textSecondary,
                  ),
                ),
                enabled: false,
              ),
            ],
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(s.close),
            ),
          ],
        );
      },
    );
  }

  void _showChangePasswordDialog() {
    final s = AppScope.of(context).strings;
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    String? errorMessage;
    bool saving = false;
    bool hideCurrent = true;
    bool hideNew = true;
    bool hideConfirm = true;

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(s.changePasswordTitle),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (errorMessage != null) ...[
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: context.palette.errorTint,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          errorMessage!,
                          style: TextStyle(color: context.palette.error),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextField(
                      controller: currentCtrl,
                      obscureText: hideCurrent,
                      decoration: InputDecoration(
                        labelText: s.currentPassword,
                        suffixIcon: IconButton(
                          icon: Icon(
                            hideCurrent
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                          ),
                          onPressed: () {
                            setDialogState(() => hideCurrent = !hideCurrent);
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: newCtrl,
                      obscureText: hideNew,
                      decoration: InputDecoration(
                        labelText: s.newPassword,
                        suffixIcon: IconButton(
                          icon: Icon(
                            hideNew
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                          ),
                          onPressed: () {
                            setDialogState(() => hideNew = !hideNew);
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: confirmCtrl,
                      obscureText: hideConfirm,
                      decoration: InputDecoration(
                        labelText: s.confirmNewPassword,
                        suffixIcon: IconButton(
                          icon: Icon(
                            hideConfirm
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                          ),
                          onPressed: () {
                            setDialogState(() => hideConfirm = !hideConfirm);
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: Text(s.cancel),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final curr = currentCtrl.text;
                          final next = newCtrl.text;
                          final conf = confirmCtrl.text;

                          if (curr.isEmpty || next.isEmpty || conf.isEmpty) {
                            setDialogState(
                              () => errorMessage = s.errFillAllFields,
                            );
                            return;
                          }
                          if (next.length < 8) {
                            setDialogState(
                              () => errorMessage = s.errPasswordTooShort,
                            );
                            return;
                          }
                          if (next != conf) {
                            setDialogState(
                              () => errorMessage = s.errPasswordMismatch,
                            );
                            return;
                          }
                          final app = AppScope.of(context);
                          setDialogState(() => saving = true);
                          String? failure;
                          try {
                            await app.changePassword(curr, next);
                          } on ApiException catch (e) {
                            failure = e.code == 'WRONG_CURRENT_PASSWORD'
                                ? s.errCurrentPasswordWrong
                                : e.message;
                          } on ApiUnreachableException {
                            failure = s.errUnreachable;
                          }
                          if (!dialogContext.mounted) return;
                          if (failure != null) {
                            setDialogState(() {
                              saving = false;
                              errorMessage = failure;
                            });
                            return;
                          }

                          Navigator.of(dialogContext).pop();
                          showMessage(context, s.passwordChanged);
                        },
                  child: Text(s.updatePassword),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _confirmLogout() {
    final app = AppScope.of(context);
    final s = app.strings;
    final p = context.palette;

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(s.logOutConfirmTitle),
          content: Text(s.logOutConfirmBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(s.cancel),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: p.error),
              onPressed: () {
                Navigator.of(dialogContext).pop();
                app.logout();
              },
              child: Text(s.logOut),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.strings;
    final p = context.palette;
    final theme = Theme.of(context);
    final session = app.session;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          children: [
            TabHeader(title: s.navSettings, description: s.settingsHint),
            const SizedBox(height: 12),

            AppCard(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    InitialsAvatar(name: session?.displayName ?? '', size: 54),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            session?.displayName ?? '',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            session?.clinicName ?? '',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: p.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            AppPanel(
              title: s.settingsGeneralSection,
              icon: Icons.shield_outlined,
              dense: true,
              child: Column(
                children: [
                  ListTile(
                    minVerticalPadding: 12,
                    leading: Icon(Icons.language_rounded, color: p.primary),
                    title: Text(s.languageTitle),
                    subtitle: Text(s.languageSubtitle),
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: p.textSecondary,
                    ),
                    onTap: _showLanguageDialog,
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    secondary: Icon(
                      Icons.lock_outline_rounded,
                      color: p.primary,
                    ),
                    title: Text(s.appLockTitle),
                    subtitle: Text(s.appLockSubtitle),
                    value: app.appLockEnabled,
                    activeThumbColor: p.primary,
                    onChanged: (val) async {
                      if (val) {
                        await _enableAppLock();
                        return;
                      }
                      await app.disableAppLock();
                      if (!context.mounted) return;
                      showMessage(context, s.appLockDisabled);
                    },
                  ),
                  const SizedBox(height: 8),
                  ListTile(
                    minVerticalPadding: 12,
                    leading: Icon(Icons.key_rounded, color: p.primary),
                    title: Text(s.changePasswordTitle),
                    subtitle: Text(s.changePasswordSubtitle),
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: p.textSecondary,
                    ),
                    onTap: _showChangePasswordDialog,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: p.error,
                side: BorderSide(color: p.error.withValues(alpha: 0.5)),
                minimumSize: const Size.fromHeight(AppLayout.touchTarget),
              ),
              onPressed: _confirmLogout,
              icon: Icon(Icons.logout_rounded, color: p.error),
              label: Text(s.logOut),
            ),
            const SizedBox(height: 32),

            Center(
              child: Column(
                children: [
                  const AppLogo(size: 44),
                  const SizedBox(height: 10),
                  Text(
                    '${s.appName} v1.0.0',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: p.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
          ],
        ),
      ),
    );
  }
}
