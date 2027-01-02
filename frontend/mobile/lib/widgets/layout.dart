import 'package:material_ui/material_ui.dart';

import 'top_controls.dart';
import 'workspace_heading.dart';

class TabHeader extends StatelessWidget {
  const TabHeader({super.key, required this.title, required this.description});

  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return WorkspaceHeading(
      top: const ConnectionChip(),
      title: title,
      description: description,
    );
  }
}
