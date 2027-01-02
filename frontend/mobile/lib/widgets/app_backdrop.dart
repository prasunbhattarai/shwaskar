import 'package:material_ui/material_ui.dart';

import '../theme/app_palette.dart';

class AppBackdrop extends StatelessWidget {
  const AppBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(color: context.palette.bg, child: child);
  }
}

class BackdropPageTransitionsBuilder extends PageTransitionsBuilder {
  const BackdropPageTransitionsBuilder(this.inner);

  final PageTransitionsBuilder inner;

  @override
  DelegatedTransitionBuilder? get delegatedTransition =>
      inner.delegatedTransition;

  @override
  Duration get transitionDuration => inner.transitionDuration;

  @override
  Duration get reverseTransitionDuration => inner.reverseTransitionDuration;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final root = Navigator.maybeOf(context, rootNavigator: true);
    final fullScreen = root == null || identical(route.navigator, root);
    return inner.buildTransitions(
      route,
      context,
      animation,
      secondaryAnimation,
      fullScreen ? AppBackdrop(child: child) : child,
    );
  }
}
