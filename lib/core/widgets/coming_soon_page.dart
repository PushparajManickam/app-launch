import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../router/app_router.dart';
import 'hero_scaffold.dart';

/// Stands in for a screen that arrives in a later phase.
class ComingSoonPage extends StatelessWidget {
  const ComingSoonPage({super.key, required this.name});

  final String name;

  @override
  Widget build(BuildContext context) => HeroScaffold(
    headline: name,
    message: 'This screen is still being built.',
    action: FilledButton(
      onPressed: () => context.go(Routes.overview),
      child: const Text('Back to your project'),
    ),
  );
}
