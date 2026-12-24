import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../shared/models/app_project.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/phase_checklist.dart';
import 'ios_catalog.dart';

class IosReleasePage extends StatelessWidget {
  const IosReleasePage({super.key, required this.project});
  final AppProject project;

  @override
  Widget build(BuildContext context) => PageBody(
    title: 'iOS release',
    intro: 'Get your app signed, built and ready for the App Store. You need a Mac, or a cloud Mac build service, for the last steps.',
    children: [
      for (final phase in iosPhases)
        if (!phase.publishing) PhaseChecklist(project: project, phase: phase),
      Align(
        alignment: Alignment.centerLeft,
        child: FilledButton(
          onPressed: () => context.go('/projects/${project.id}/listing'),
          child: const Text('Continue to App Store publishing'),
        ),
      ),
    ],
  );
}
