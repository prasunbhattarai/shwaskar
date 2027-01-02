import 'package:material_ui/material_ui.dart';

import '../theme/app_palette.dart';
import '../theme/app_theme.dart';
import 'app_card.dart';

class ListCard extends StatelessWidget {
  const ListCard({
    super.key,
    required this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  final Widget leading;
  final String title;
  final String? subtitle;

  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sub = subtitle;

    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 68),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Row(
          children: [
            leading,
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(height: 1.3),
                  ),
                  if (sub != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      sub,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 8), trailing!],
          ],
        ),
      ),
    );
    if (!AppCard.isInside(context)) return AppCard(onTap: onTap, child: row);
    return Material(
      color: context.palette.bg,
      borderRadius: BorderRadius.circular(AppLayout.tileRadius),
      clipBehavior: Clip.antiAlias,
      child: onTap == null ? row : InkWell(onTap: onTap, child: row),
    );
  }
}

class ListAvatar extends StatelessWidget {
  const ListAvatar({super.key, required this.name});

  final String name;

  @override
  Widget build(BuildContext context) => InitialsAvatar(name: name, size: 44);
}

class ListSection extends StatelessWidget {
  const ListSection({
    super.key,
    required this.children,
    this.label,
    this.count,
  });

  final List<Widget> children;
  final String? label;

  final int? count;

  @override
  Widget build(BuildContext context) {
    final heading = label;
    final n = count;
    final textTheme = Theme.of(context).textTheme;
    final inside = AppCard.isInside(context);
    final group = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (heading != null) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              children: [
                Flexible(
                  child: Semantics(
                    header: true,
                    child: Text(
                      heading,
                      style: inside
                          ? textTheme.bodySmall
                          : textTheme.titleMedium,
                    ),
                  ),
                ),
                if (n != null) ...[
                  const SizedBox(width: 6),
                  Text(
                    '$n',
                    style: textTheme.bodySmall?.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
        for (final (i, child) in children.indexed) ...[
          if (i > 0) const SizedBox(height: 8),
          child,
        ],
      ],
    );
    if (inside) return group;
    return AppCard(
      child: Padding(padding: const EdgeInsets.all(12), child: group),
    );
  }
}
