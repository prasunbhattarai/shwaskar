import 'package:material_ui/material_ui.dart';

import '../theme/app_palette.dart';

class AppLogo extends StatelessWidget {
  const AppLogo({
    super.key,
    this.size = 64,
    this.borderRadius,
    this.showContainer = false,
    this.semanticLabel = 'Shwaskar Logo',
  });

  final double size;

  final BorderRadius? borderRadius;

  final bool showContainer;

  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final radius = borderRadius ?? BorderRadius.circular(size * 0.25);

    final image = Image.asset(
      'assets/branding/app_logo.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      semanticLabel: semanticLabel,
      errorBuilder: (context, error, stackTrace) {
        return Icon(
          Icons.graphic_eq_rounded,
          size: size * 0.75,
          color: p.primary,
        );
      },
    );

    if (!showContainer) {
      return Semantics(
        label: semanticLabel,
        image: true,
        child: SizedBox(width: size, height: size, child: image),
      );
    }

    return Semantics(
      label: semanticLabel,
      image: true,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: radius,
          border: Border.all(color: p.divider),
        ),
        child: image,
      ),
    );
  }
}
