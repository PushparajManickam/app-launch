import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'hero_scaffold.dart';

class NotFoundPage extends StatelessWidget {
  const NotFoundPage({super.key});

  @override
  Widget build(BuildContext context) => HeroScaffold(
    headline: 'Page not found',
    message: 'Nothing lives at this address. It may have moved.',
    action: FilledButton(
      onPressed: () => context.go('/'),
      child: const Text('Go to the home page'),
    ),
  );
}
