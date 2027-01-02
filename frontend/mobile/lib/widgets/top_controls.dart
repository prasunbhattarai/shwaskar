import 'package:material_ui/material_ui.dart';

import '../app_controller.dart';
import '../theme/app_palette.dart';
import '../theme/app_theme.dart';

void showMessage(BuildContext context, String text) =>
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));

class ConnectionChip extends StatelessWidget {
  const ConnectionChip({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = context.palette;
    final online = app.online;
    final label = online ? app.strings.online : app.strings.offline;
    final color = online ? p.textSecondary : p.onOffline;

    return Semantics(
      label: label,
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppLayout.touchTarget),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            constraints: const BoxConstraints(minHeight: 32),
            decoration: BoxDecoration(
              color: online ? p.surface : p.offline,
              borderRadius: BorderRadius.circular(999),
              border: online ? Border.all(color: p.cardBorder) : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  online ? Icons.cloud_done_outlined : Icons.cloud_off_rounded,
                  size: 18,
                  color: color,
                ),
                if (!compact) ...[
                  const SizedBox(width: 8),
                  Text(
                    label,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: color, fontWeight: FontWeight.w600),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class StatusBanner extends StatelessWidget {
  const StatusBanner({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: p.errorTint,
          borderRadius: BorderRadius.circular(AppLayout.controlRadius),
          border: Border.all(color: p.error.withValues(alpha: 0.18)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.warning_amber_rounded, color: p.error, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: Theme.of(context).textTheme.bodyLarge
                    ?.copyWith(color: p.error),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
