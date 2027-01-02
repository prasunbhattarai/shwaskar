import 'package:material_ui/material_ui.dart';

import '../app_controller.dart';
import '../theme/app_palette.dart';
import '../theme/app_theme.dart';

class NumberStepper extends StatelessWidget {
  const NumberStepper({
    super.key,
    required this.value,
    required this.label,
    required this.onChanged,
    this.min = 0,
    required this.max,
  });

  final int value;

  final String label;
  final ValueChanged<int> onChanged;
  final int min;
  final int max;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context).strings;
    final p = context.palette;

    Widget button(IconData icon, String tooltip, int next) => IconButton.filled(
      onPressed: next < min || next > max ? null : () => onChanged(next),
      tooltip: tooltip,
      style: IconButton.styleFrom(
        backgroundColor: p.primaryTint2,
        foregroundColor: p.primaryStrong,
        fixedSize: const Size.square(AppLayout.touchTarget),
      ),
      icon: Icon(icon),
    );

    return Row(
      children: [
        button(Icons.remove_rounded, s.decrease, value - 1),
        Expanded(
          child: Semantics(
            liveRegion: true,
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
        ),
        button(Icons.add_rounded, s.increase, value + 1),
      ],
    );
  }
}
