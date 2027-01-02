import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../app_controller.dart';
import '../theme/app_palette.dart';
import '../theme/app_theme.dart';

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  void _select(int index) =>
      shell.goBranch(index, initialLocation: index == shell.currentIndex);

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context).strings;
    final p = context.palette;
    final destinations = [
      (Icons.people_outline_rounded, Icons.people_rounded, s.navPatients),
      (Icons.settings_outlined, Icons.settings_rounded, s.navSettings),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= AppLayout.railBreakpoint) {
          return Scaffold(
            body: SafeArea(
              child: Row(
                children: [
                  NavigationRail(
                    selectedIndex: shell.currentIndex,
                    onDestinationSelected: _select,
                    extended: true,
                    minExtendedWidth: 176,
                    destinations: [
                      for (final (icon, selected, label) in destinations)
                        NavigationRailDestination(
                          icon: Icon(icon),
                          selectedIcon: Icon(selected),
                          label: Text(label),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                        ),
                    ],
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(child: shell),
                ],
              ),
            ),
          );
        }
        return Scaffold(
          body: SafeArea(child: shell),
          bottomNavigationBar: DecoratedBox(
            decoration: BoxDecoration(
              color: p.surface,
              border: Border(top: BorderSide(color: p.cardBorder)),
            ),
            child: NavigationBar(
              selectedIndex: shell.currentIndex,
              onDestinationSelected: _select,
              destinations: [
                for (final (icon, selected, label) in destinations)
                  NavigationDestination(
                    icon: Icon(icon),
                    selectedIcon: Icon(selected),
                    label: label,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
