import 'package:go_router/go_router.dart';

import '../../features/home/presentation/home_page.dart';
import '../widgets/not_found_page.dart';

GoRouter createRouter(String initialLocation) => GoRouter(
  initialLocation: initialLocation,
  routes: [
    GoRoute(
      path: '/',
      pageBuilder: (_, _) => const NoTransitionPage(child: HomePage()),
    ),
  ],
  errorPageBuilder: (_, _) => const NoTransitionPage(child: NotFoundPage()),
);
