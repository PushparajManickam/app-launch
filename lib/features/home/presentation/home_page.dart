import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/hero_scaffold.dart';

/// Placeholder until the landing page arrives in phase 2.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) => const HeroScaffold(
    headline: 'Your app works. Now get it in the stores.',
    message: 'The new AppLaunch is being built. Project setup arrives next.',
  );
}
