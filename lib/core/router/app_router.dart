import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../features/checklist/presentation/checklist_page.dart';
import '../../features/dashboard/presentation/dashboard_page.dart';
import '../../features/landing/presentation/landing_page.dart';
import '../../features/logo/presentation/logo_page.dart';
import '../../features/project/domain/project.dart';
import '../../features/project/presentation/coming_soon_page.dart';
import '../../features/project/presentation/project_cubit.dart';
import '../../features/project/presentation/store_cubit.dart';
import '../../features/release/presentation/release_page.dart';
import '../../features/setup/presentation/setup_page.dart';
import '../../features/validator/presentation/validator_page.dart';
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
    ShellRoute(
      pageBuilder: (_, _, child) => NoTransitionPage(
        child: BlocProvider(
          create: (_) => StoreCubit(
            Store.values.firstWhere(project.state!.stores.contains),
          ),
          child: child,
        ),
      ),
      routes: [
        GoRoute(
          path: Routes.overview,
          pageBuilder: (_, _) => const NoTransitionPage(child: DashboardPage()),
        ),
        GoRoute(
          path: Routes.release,
          pageBuilder: (_, state) => NoTransitionPage(
            child: ReleasePage(openStep: state.uri.queryParameters['step']),
          ),
        ),
        GoRoute(
          path: Routes.checklist,
          pageBuilder: (_, _) => const NoTransitionPage(child: ChecklistPage()),
        ),
        GoRoute(
          path: Routes.logo,
          pageBuilder: (_, _) => const NoTransitionPage(child: LogoPage()),
        ),
        GoRoute(
          path: Routes.validator,
          pageBuilder: (_, _) => const NoTransitionPage(child: ValidatorPage()),
        ),
        GoRoute(
          path: Routes.screenshots,
          pageBuilder: (_, _) => const NoTransitionPage(
            child: ComingSoonPage(
              route: Routes.screenshots,
              name: 'Screenshot studio',
            ),
          ),
        ),
      ],
    ),
  ],
  errorPageBuilder: (_, _) => const NoTransitionPage(child: NotFoundPage()),
);
