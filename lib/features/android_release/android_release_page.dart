import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../shared/models/app_project.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/phase_checklist.dart';
import 'android_catalog.dart';

class AndroidReleasePage extends StatelessWidget {
  const AndroidReleasePage({super.key, required this.project});
  final AppProject project;

  @override
  Widget build(BuildContext context) => PageBody(
    title: 'Android release',
    intro: 'Get your app signed, built and ready for Google Play. The commands already use your app’s details.',
    children: [
      for (final phase in androidPhases)
        if (!phase.publishing) PhaseChecklist(project: project, phase: phase),
      Align(
        alignment: Alignment.centerLeft,
        child: FilledButton(
          onPressed: () => context.go('/projects/${project.id}/listing'),
          child: const Text('Continue to Google Play publishing'),
        ),
      ),
    ],
  );
}
