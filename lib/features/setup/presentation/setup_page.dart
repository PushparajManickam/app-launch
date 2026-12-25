import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/store_limits.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/brand.dart';
import '../../../core/widgets/heading.dart';
import '../../project/domain/project.dart';
import '../../project/presentation/project_cubit.dart';
import 'check_tile.dart';
import 'preview_panel.dart';
import 'setup_cubit.dart';

class SetupPage extends StatelessWidget {
  const SetupPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => SetupCubit(context.read<ProjectCubit>().state),
    child: Scaffold(
      body: LayoutBuilder(
        builder: (context, box) {
          final side = context.fluid(0.06, 20, 96);
          final form = Padding(
            padding: EdgeInsets.fromLTRB(side, 32, side, 48),
            child: const _Form(),
          );
          if (box.maxWidth < 680) {
            return SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [form, const PreviewPanel()],
              ),
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(flex: 3, child: SingleChildScrollView(child: form)),
              const Expanded(flex: 2, child: PreviewPanel()),
            ],
          );
        },
      ),
    ),
  );
}

class _Form extends StatelessWidget {
  const _Form();

  @override
  Widget build(BuildContext context) {
    final step = context.select((SetupCubit c) => c.state.step);
    final t = context.tokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 12,
          children: [
            const Brand(),
            Semantics(
              liveRegion: true,
              child: Text(
                'Step ${step + 1} of ${SetupState.stepCount}',
                style: context.text.bodyLarge!.copyWith(color: t.muted),
              ),
            ),
          ],
        ),
        const SizedBox(height: 40),
        Row(
          spacing: 8,
          children: [
            for (var i = 0; i < SetupState.stepCount; i++)
              Expanded(
                child: Container(
                  height: 6,
                  decoration: BoxDecoration(
                    color: i <= step ? t.violet : t.lavender,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 40),
        Align(
          alignment: Alignment.centerLeft,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: switch (step) {
              0 => const _NameStep(),
              1 => const _StoresStep(),
              _ => const _ReadyStep(),
            },
          ),
        ),
        const SizedBox(height: 40),
        const _Actions(),
      ],
    );
  }
}

class _StepIntro extends StatelessWidget {
  const _StepIntro(this.title, this.text);

  final String title;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 28),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        Heading(
          title,
          level: 1,
          style: context.tokens.heading(
            context.fluid(0.036, 34, 50),
            weight: FontWeight.w700,
            height: 1.05,
          ),
        ),
        Text(
          text,
          style: context.text.bodyLarge!.copyWith(
            fontSize: 18,
            color: context.tokens.muted,
          ),
        ),
      ],
    ),
  );
}

class _NameStep extends StatefulWidget {
  const _NameStep();

  @override
  State<_NameStep> createState() => _NameStepState();
}

class _NameStepState extends State<_NameStep> {
  late final SetupCubit _cubit = context.read();
  late final _name = TextEditingController(text: _cubit.state.name);
  late final _id = TextEditingController(text: _cubit.state.packageId);

  @override
  void dispose() {
    _name.dispose();
    _id.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<SetupCubit>().state;
    final limit = PlayLimits.appName.value;
    final id = state.packageId;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _StepIntro(
          'What is your app called?',
          'You can change the name later. The package ID is permanent once '
              'you publish.',
        ),
        _Field(
          label: 'App name',
          controller: _name,
          onChanged: _cubit.setName,
          formatters: [LengthLimitingTextInputFormatter(limit)],
          help: '${state.name.characters.length} of $limit characters',
        ),
        const SizedBox(height: 28),
        _Field(
          label: 'Package ID',
          controller: _id,
          onChanged: _cubit.setPackageId,
          keyboardType: TextInputType.url,
          help: appStoreAllows(id)
              ? 'Usually your website backwards, then the app name.'
              : 'Fine for Google Play, but the App Store does not allow '
                    'underscores.',
          error: id.isEmpty || isValidPackageId(id)
              ? null
              : 'Use lowercase words joined by dots, like com.yourname.app.',
        ),
      ],
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.controller,
    required this.onChanged,
    required this.help,
    this.error,
    this.formatters,
    this.keyboardType,
  });

  final String label;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final String help;
  final String? error;
  final List<TextInputFormatter>? formatters;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8,
    children: [
      ExcludeSemantics(
        child: Text(
          label,
          style: context.text.bodyLarge!.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      Semantics(
        label: label,
        child: TextField(
          controller: controller,
          onChanged: onChanged,
          inputFormatters: formatters,
          keyboardType: keyboardType,
          autocorrect: false,
          enableSuggestions: false,
          style: context.text.bodyLarge!.copyWith(fontSize: 19, height: 1.2),
          decoration: InputDecoration(helperText: help, errorText: error),
        ),
      ),
    ],
  );
}

class _StoresStep extends StatelessWidget {
  const _StoresStep();

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<SetupCubit>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _StepIntro(
          'Where will you publish?',
          'Each store gets its own checklist.',
        ),
        for (final (store, needs) in const [
          (
            Store.googlePlay,
            'Needs a Play Console account with a one-time fee.',
          ),
          (
            Store.appStore,
            'Needs a yearly Apple Developer membership and a Mac to build on.',
          ),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 28),
            child: CheckTile(
              title: store.label,
              subtitle: needs,
              value: cubit.state.stores.contains(store),
              onChanged: () => cubit.toggleStore(store),
            ),
          ),
      ],
    );
  }
}

class _ReadyStep extends StatelessWidget {
  const _ReadyStep();

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<SetupCubit>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _StepIntro(
          'What do you have so far?',
          'Tick what is finished. Nothing ticked is fine too.',
        ),
        for (final item in Ready.values)
          CheckTile(
            title: item.label,
            value: cubit.state.ready.contains(item),
            onChanged: () => cubit.toggleReady(item),
          ),
      ],
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions();

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<SetupCubit>();
    final state = cubit.state;
    final isNew = context.read<ProjectCubit>().state == null;
    return Wrap(
      spacing: 24,
      runSpacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        FilledButton(
          onPressed: !state.canContinue
              ? null
              : state.isLastStep
              ? () => _save(context, cubit.project)
              : cubit.next,
          child: Text(
            !state.isLastStep
                ? 'Continue'
                : isNew
                ? 'Create project'
                : 'Save project',
          ),
        ),
        if (state.step > 0)
          TextButton(
            onPressed: cubit.back,
            style: context.tokens.plainLink(
              context.text.labelLarge!,
              context.tokens.violetDark,
            ),
            child: const Text('Back'),
          ),
      ],
    );
  }

  Future<void> _save(BuildContext context, Project project) async {
    try {
      await context.read<ProjectCubit>().save(project);
      if (context.mounted) context.go(Routes.overview);
    } on Object {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'The project could not be saved. Allow this site to store data in '
            'your browser, then try again.',
          ),
        ),
      );
    }
  }
}
