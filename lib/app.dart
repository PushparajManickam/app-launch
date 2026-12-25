import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'core/browser/browser.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/logo/presentation/symbol_cubit.dart';
import 'features/project/presentation/project_cubit.dart';

/// Reading order, except for parts with an order of their own.
final _tabOrder = OrderedTraversalPolicy(
  requestFocusCallback: (node, {alignment, alignmentPolicy, duration, curve}) {
    node.requestFocus();
    // Scrolls until the ring around the control shows too.
    node.context!.findRenderObject()!.showOnScreen(
      rect: (Offset.zero & node.size).inflate(12),
    );
  },
);

class AppLaunch extends StatefulWidget {
  const AppLaunch({
    super.key,
    required this.project,
    required this.symbol,
    required this.browser,
    this.initialLocation = '/',
  });

  final ProjectCubit project;
  final SymbolCubit symbol;
  final Browser browser;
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
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider.value(value: widget.project),
      BlocProvider.value(value: widget.symbol),
      RepositoryProvider.value(value: widget.browser),
    ],
    child: MaterialApp.router(
      title: 'AppLaunch',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      routerConfig: _router,
      builder: (_, page) =>
          FocusTraversalGroup(policy: _tabOrder, child: page!),
    ),
  );
}
