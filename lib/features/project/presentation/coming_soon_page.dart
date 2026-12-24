import 'package:material_ui/material_ui.dart';

import 'workspace_page.dart';

/// Stands in for a screen that arrives in a later phase.
class ComingSoonPage extends StatelessWidget {
  const ComingSoonPage({super.key, required this.route, required this.name});

  final String route;
  final String name;

  @override
  Widget build(BuildContext context) => WorkspacePage(
    route: route,
    title: (_, _) => name,
    summary: (_, _) => 'This screen is still being built.',
    content: (_, _) => const SizedBox(),
  );
}
