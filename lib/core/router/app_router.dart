import 'package:go_router/go_router.dart';

import '../../features/landing/presentation/landing_page.dart';
import '../../features/project/presentation/overview_page.dart';
import '../../features/project/presentation/project_cubit.dart';
import '../../features/setup/presentation/setup_page.dart';
import '../widgets/coming_soon_page.dart';
import '../widgets/not_found_page.dart';

abstract final class Routes {
  static const landing = '/';
  static const setup = '/setup';
  static const overview = '/app/overview';
  static const logo = '/app/logo';
  static const screenshots = '/app/screenshots';
  static const validator = '/app/validator';
  static const release = '/app/release';
  static const checklist = '/app/checklist';
}

GoRouter createRouter(String initialLocation, ProjectCubit project) => GoRouter(
  initialLocation: initialLocation,
  redirect: (_, state) =>
      state.uri.path.startsWith('/app/') && project.state == null
      ? Routes.setup
      : null,
  routes: [
    GoRoute(
      path: Routes.landing,
      pageBuilder: (_, _) => const NoTransitionPage(child: LandingPage()),
    ),
    GoRoute(
      path: Routes.setup,
      pageBuilder: (_, _) => const NoTransitionPage(child: SetupPage()),
    ),
    GoRoute(
      path: Routes.overview,
      pageBuilder: (_, _) => const NoTransitionPage(child: OverviewPage()),
    ),
    // Each entry goes when its screen is built.
    for (final (path, name) in const [
      (Routes.logo, 'Logo studio'),
      (Routes.screenshots, 'Screenshot studio'),
      (Routes.validator, 'Asset validator'),
      (Routes.release, 'Release guide'),
      (Routes.checklist, 'Publishing checklist'),
    ])
      GoRoute(
        path: path,
        pageBuilder: (_, _) =>
            NoTransitionPage(child: ComingSoonPage(name: name)),
      ),
  ],
  errorPageBuilder: (_, _) => const NoTransitionPage(child: NotFoundPage()),
);
