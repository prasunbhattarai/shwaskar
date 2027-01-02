import 'package:material_ui/material_ui.dart';

import '../app_controller.dart';
import '../theme/app_palette.dart';
import '../widgets/app_logo.dart';

class LockScreen extends StatefulWidget {
  const LockScreen({super.key});

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  static const _maxAttempts = 5;
  String _pin = '';
  int _wrong = 0;
  bool _error = false;

  void _press(String digit) {
    if (_pin.length >= pinLength) return;
    setState(() {
      _pin += digit;
      _error = false;
    });
    if (_pin.length == pinLength) _check();
  }

  void _check() {
    final app = AppScope.of(context);
    if (app.unlock(_pin)) return;
    _wrong++;
    if (_wrong >= _maxAttempts) {
      app.logout();
      return;
    }
    setState(() {
      _pin = '';
      _error = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.strings;
    final p = context.palette;
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              const AppLogo(size: 64),
              const SizedBox(height: 16),
              Text(s.lockTitle, style: theme.textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(
                _error
                    ? s.wrongPin(_maxAttempts - _wrong)
                    : s.lockSubtitle(app.session?.displayName ?? ''),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: _error ? p.error : p.textSecondary,
                ),
              ),
              const SizedBox(height: 24),
              PinDots(filled: _pin.length),
              const Spacer(),
              PinPad(
                onDigit: _press,
                onDelete: () => setState(() {
                  if (_pin.isNotEmpty) {
                    _pin = _pin.substring(0, _pin.length - 1);
                  }
                }),
              ),
              const SizedBox(height: 12),
              TextButton(onPressed: app.logout, child: Text(s.logOutInstead)),
            ],
          ),
        ),
      ),
    );
  }
}

const pinLength = 4;

class PinDots extends StatelessWidget {
  const PinDots({super.key, required this.filled});

  final int filled;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < pinLength; i++)
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 8),
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: i < filled ? p.primary : Colors.transparent,
              border: Border.all(color: p.primary, width: 2),
            ),
          ),
      ],
    );
  }
}

class PinPad extends StatelessWidget {
  const PinPad({super.key, required this.onDigit, required this.onDelete});

  final ValueChanged<String> onDigit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context).strings;
    Widget key(String label, VoidCallback onTap, {IconData? icon}) => Expanded(
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: SizedBox(
          height: 64,
          child: OutlinedButton(
            onPressed: onTap,
            child: icon != null
                ? Icon(icon, semanticLabel: label)
                : Text(label, style: Theme.of(context).textTheme.headlineSmall),
          ),
        ),
      ),
    );
    return Column(
      children: [
        for (final row in const [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
        ])
          Row(children: [for (final d in row) key(d, () => onDigit(d))]),
        Row(
          children: [
            const Expanded(child: SizedBox()),
            key('0', () => onDigit('0')),
            key(s.deleteDigit, onDelete, icon: Icons.backspace_outlined),
          ],
        ),
      ],
    );
  }
}
