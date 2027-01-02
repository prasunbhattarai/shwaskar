import 'package:material_ui/material_ui.dart';

import '../theme/app_palette.dart';
import '../theme/app_theme.dart';

class WorkspaceHeading extends StatelessWidget {
  const WorkspaceHeading({
    super.key,
    required this.title,
    required this.description,
    this.top,
  });

  final String title;
  final String description;

  final Widget? top;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = Theme.of(context).textTheme;
    return Material(
      color: p.primaryStrong,
      borderRadius: BorderRadius.circular(AppLayout.heroRadius),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final spacious =
              constraints.maxWidth >=
              260 * MediaQuery.textScalerOf(context).scale(1);
          return Padding(
            padding: EdgeInsets.fromLTRB(20, top == null ? 24 : 6, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (top != null)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: top,
                  ),
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    if (spacious)
                      const PositionedDirectional(
                        end: -16,
                        top: -6,
                        width: 124,
                        height: 93,
                        child: ExcludeSemantics(child: LungContour()),
                      ),
                    ConstrainedBox(
                      constraints: BoxConstraints(minHeight: spacious ? 80 : 0),
                      child: Padding(
                        padding: EdgeInsetsDirectional.only(
                          end: spacious ? 112 : 0,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Semantics(
                              header: true,
                              child: Text(
                                title,
                                style: text.headlineSmall?.copyWith(
                                  color: p.onPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              description,
                              style: text.bodySmall?.copyWith(
                                color: p.primaryTint2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class LungContour extends StatelessWidget {
  const LungContour({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return CustomPaint(
      painter: _LungContourPainter(
        contour: p.primarySoft.withValues(alpha: 0.75),
        airway: p.monitorSignal,
      ),
    );
  }
}

class _LungContourPainter extends CustomPainter {
  const _LungContourPainter({required this.contour, required this.airway});

  final Color contour;
  final Color airway;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round
      ..color = contour;
    final tube = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..color = airway;

    canvas
      ..save()
      ..scale(size.width / 160, size.height / 120);
    for (final side in const [-1.0, 1.0]) {
      canvas
        ..save()
        ..translate(80, 2)
        ..scale(side, 1);
      for (var i = 0; i < 8; i++) {
        final d = i * 1.9;
        canvas.drawPath(
          Path()
            ..moveTo(8 + d, 35 + d)
            ..cubicTo(18 + d, 5 + d, 43 - d, 35 + d, 52 - d, 78)
            ..cubicTo(62 - d, 118 - d, 43 - d, 101 - d, 21 + d / 3, 95 - d)
            ..cubicTo(5 + d, 91 - d, 4 + d, 71, 8 + d, 35 + d),
          line,
        );
      }
      canvas
        ..drawPath(
          Path()
            ..moveTo(2, 10)
            ..lineTo(2, 41)
            ..quadraticBezierTo(3, 49, 25, 65),
          tube,
        )
        ..restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LungContourPainter old) =>
      old.contour != contour || old.airway != airway;
}
