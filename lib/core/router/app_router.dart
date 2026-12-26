import 'package:flutter/semantics.dart' show SemanticsRole;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/checklist/presentation/checklist_page.dart';
import '../../features/dashboard/presentation/dashboard_page.dart';
import '../../features/landing/presentation/landing_page.dart';
import '../../features/logo/presentation/logo_page.dart';
import '../../features/project/domain/project.dart';
import '../../features/project/presentation/project_cubit.dart';
import '../../features/project/presentation/projects_page.dart';
import '../../features/project/presentation/store_cubit.dart';
import '../../features/release/presentation/release_page.dart';
import '../../features/screenshots/presentation/screenshots_page.dart';
import '../../features/setup/presentation/setup_page.dart';
import '../../features/validator/presentation/validator_page.dart';
import '../theme/app_theme.dart';
import '../widgets/not_found_page.dart';
import '../widgets/section.dart';

abstract final class Routes {
  static const landing = '/';
  static const setup = '/setup';
  static const newProject = '/setup?new=yes';
  static const projects = '/projects';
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
      (state.uri.path.startsWith('/app/') ||
              state.uri.path == Routes.projects) &&
          project.state == null
      ? Routes.setup
      : null,
  routes: [
    GoRoute(
      path: Routes.landing,
      pageBuilder: (_, _) => _page(
        null,
        const Section(role: SemanticsRole.main, child: LandingPage()),
      ),
    ),
    GoRoute(
      path: Routes.setup,
      pageBuilder: (_, state) {
        final isNew = state.uri.queryParameters.containsKey('new');
        return _page(
          'Set up your app',
          Section(
            role: SemanticsRole.main,
            // The key starts the form again when only the address changes.
            child: SetupPage(key: ValueKey(isNew), isNew: isNew),
          ),
        );
      },
    ),
    GoRoute(
      path: Routes.projects,
      pageBuilder: (_, _) => _page(
        'Your projects',
        const Section(role: SemanticsRole.main, child: ProjectsPage()),
      ),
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
          pageBuilder: (_, _) => _page('Overview', const DashboardPage()),
        ),
        GoRoute(
          path: Routes.release,
          pageBuilder: (_, state) => _page(
            'Release guide',
            ReleasePage(openStep: state.uri.queryParameters['step']),
          ),
        ),
        GoRoute(
          path: Routes.checklist,
          pageBuilder: (_, _) =>
              _page('Publishing checklist', const ChecklistPage()),
        ),
        GoRoute(
          path: Routes.logo,
          pageBuilder: (_, _) => _page('Logo studio', const LogoPage()),
        ),
        GoRoute(
          path: Routes.validator,
          pageBuilder: (_, _) => _page('Validator', const ValidatorPage()),
        ),
        GoRoute(
          path: Routes.screenshots,
          pageBuilder: (_, state) => _page(
            'Screenshot studio',
            ScreenshotsPage(openSize: state.uri.queryParameters['size']),
          ),
        ),
      ],
    ),
  ],
  errorPageBuilder: (_, _) => _page(
    'Page not found',
    const Section(role: SemanticsRole.main, child: NotFoundPage()),
  ),
);

/// Opens without an animation, and puts its [name] in the browser tab.
NoTransitionPage<void> _page(String? name, Widget child) => NoTransitionPage(
  child: Builder(
    builder: (context) => Title(
      title: [?name, 'AppLaunch'].join(' | '),
      color: context.tokens.violet,
      child: child,
    ),
  ),
);
