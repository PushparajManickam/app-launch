import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/project/presentation/project_cubit.dart';

class AppLaunch extends StatefulWidget {
  const AppLaunch({
    super.key,
    required this.project,
    this.initialLocation = '/',
  });

  final ProjectCubit project;
  final String initialLocation;

  @override
  State<AppLaunch> createState() => _AppLaunchState();
}

class _AppLaunchState extends State<AppLaunch> {
  late final GoRouter _router = createRouter(
    widget.initialLocation,
    widget.project,
  );

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocProvider.value(
    value: widget.project,
    child: MaterialApp.router(
      title: 'AppLaunch',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      routerConfig: _router,
    ),
  );
}
