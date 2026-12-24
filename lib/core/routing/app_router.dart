import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/ai_assistant/assistant_page.dart';
import '../../features/android_release/android_release_page.dart';
import '../../features/asset_validator/asset_validator_page.dart';
import '../../features/branding/icon_studio_page.dart';
import '../../features/dashboard/projects_page.dart';
import '../../features/dashboard/readiness_page.dart';
import '../../features/ios_release/ios_release_page.dart';
import '../../features/landing/landing_page.dart';
import '../../features/onboarding/project_form_page.dart';
import '../../features/screenshot_studio/screenshot_studio_page.dart';
import '../../features/store_publishing/store_publishing_page.dart';
import '../../shared/models/app_project.dart';
import '../../shared/widgets/app_shell.dart';
import '../../shared/widgets/common.dart';
import '../services/projects.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', pageBuilder: (_, s) => _fade(s, const LandingPage())),
      GoRoute(
        path: '/projects',
        pageBuilder: (_, s) => _fade(s, const ProjectsPage()),
        routes: [
          GoRoute(
            path: 'new',
            pageBuilder: (_, s) => _fade(
              s,
              ProjectFormPage(
                initialName: s.uri.queryParameters['name'] ?? '',
                initialColor: ColorField.parseHex(
                  s.uri.queryParameters['color'] ?? '',
                ),
              ),
            ),
          ),
          GoRoute(
            path: ':id',
            pageBuilder: (_, s) =>
                _project(s, '', (p) => ReadinessPage(project: p)),
            routes: [
              _section('edit', (p) => ProjectFormPage(existing: p)),
              _section('icon', (p) => IconStudioPage(project: p)),
              _section('screenshots', (p) => ScreenshotStudioPage(project: p)),
              _section('validator', (p) => AssetValidatorPage(projectId: p.id)),
              _section('android', (p) => AndroidReleasePage(project: p)),
              _section('ios', (p) => IosReleasePage(project: p)),
              _section('listing', (p) => StorePublishingPage(project: p)),
              _section('assistant', (p) => AssistantPage(project: p)),
            ],
          ),
        ],
      ),
    ],
    errorPageBuilder: (_, s) => _fade(
      s,
      const _Missing(
        title: 'This page does not exist',
        detail: 'The address may be mistyped or out of date.',
      ),
    ),
  );
  ref.onDispose(router.dispose);
  return router;
});

GoRoute _section(String path, Widget Function(AppProject) build) =>
    GoRoute(path: path, pageBuilder: (_, s) => _project(s, path, build));

Page<void> _project(
  GoRouterState state,
  String section,
  Widget Function(AppProject) build,
) {
  final id = state.pathParameters['id']!;
  return _fade(
    state,
    Consumer(
      builder: (context, ref, _) {
        final project = ref.watch(projectProvider(id));
        if (project == null) {
          return const _Missing(
            title: 'This project is not in this browser',
            detail: 'Projects are saved on the device where you made them.',
          );
        }
        return ProjectShell(
          project: project,
          section: section,
          child: build(project),
        );
      },
    ),
  );
}

Page<void> _fade(GoRouterState state, Widget child) => CustomTransitionPage(
  key: state.pageKey,
  transitionDuration: const Duration(milliseconds: 160),
  reverseTransitionDuration: const Duration(milliseconds: 100),
  transitionsBuilder: (context, animation, _, child) =>
      MediaQuery.disableAnimationsOf(context)
      ? child
      : FadeTransition(opacity: animation, child: child),
  child: child,
);

class _Missing extends StatelessWidget {
  const _Missing({required this.title, required this.detail});
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: PageBody(
      title: title,
      intro: detail,
      actions: [
        FilledButton(
          onPressed: () => context.go('/projects'),
          child: const Text('Go to your apps'),
        ),
      ],
      children: const [],
    ),
  );
}
