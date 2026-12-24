import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/services/projects.dart';
import '../../core/utils/validators.dart';
import '../../shared/models/app_project.dart';
import '../../shared/models/icon_design.dart';
import '../../shared/models/store_listing.dart';
import '../../shared/widgets/app_shell.dart';
import '../../shared/widgets/common.dart';

/// Three guided steps for a new app. Given [existing], shows every field at
/// once to edit it.
class ProjectFormPage extends ConsumerStatefulWidget {
  const ProjectFormPage({
    super.key,
    this.existing,
    this.initialName = '',
    this.initialColor,
  });
  final AppProject? existing;
  final String initialName;

  /// Icon colour carried over from the landing page demo.
  final int? initialColor;

  @override
  ConsumerState<ProjectFormPage> createState() => _ProjectFormPageState();
}

class _ProjectFormPageState extends ConsumerState<ProjectFormPage> {
  static const _titles = ['Your app', 'Stores and IDs', 'First version'];

  final _form = GlobalKey<FormState>();
  late final _old = widget.existing;
  late final _name = TextEditingController(
    text: _old?.name ?? widget.initialName,
  );
  final _publisher = TextEditingController();
  late final _androidId = TextEditingController(text: _old?.androidId);
  late final _bundleId = TextEditingController(text: _old?.bundleId);
  late final _version = TextEditingController(text: _old?.version ?? '1.0.0');
  late final _build = TextEditingController(text: '${_old?.buildNumber ?? 1}');
  late var _framework = _old?.framework ?? Framework.flutter;
  late var _platforms = _old?.platforms ?? {...AppPlatform.values};
  int _step = 0;

  @override
  void dispose() {
    for (final c in [
      _name, _publisher, _androidId, _bundleId, _version, _build, //
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _next() {
    if (!_form.currentState!.validate()) return;
    if (_step == 0) {
      final id = suggestAppId(_publisher.text, _name.text);
      if (_androidId.text.isEmpty) _androidId.text = id;
      if (_bundleId.text.isEmpty) _bundleId.text = id;
    }
    setState(() => _step++);
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final notifier = ref.read(projectsProvider.notifier);
    AppProject apply(AppProject p) => p.copyWith(
      name: _name.text.trim(),
      framework: _framework,
      platforms: _platforms,
      androidId: _androidId.text.trim(),
      bundleId: _bundleId.text.trim(),
      version: _version.text.trim(),
      buildNumber: int.parse(_build.text.trim()),
    );
    if (_old case final old?) {
      notifier.edit(old.id, apply);
      showMessage(context, 'Saved');
      return;
    }
    final name = _name.text.trim();
    final color = widget.initialColor;
    final project = apply(
      AppProject(
        id: DateTime.now().microsecondsSinceEpoch.toRadixString(36),
        name: name,
        framework: _framework,
        platforms: _platforms,
        listing: const StoreListing().set(ListingField.title, name),
        icon: color == null
            ? null
            : IconDesign.forName(name, background: color),
      ),
    );
    notifier.add(project);
    context.go('/projects/${project.id}');
  }

  @override
  Widget build(BuildContext context) {
    final editing = _old != null;
    final sections = [_appFields, _storeFields, _versionFields];
    final form = Form(
      key: _form,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (editing)
                for (final (i, section) in sections.indexed) ...[
                  if (i > 0) const SizedBox(height: 32),
                  ...section(context),
                ]
              else
                ...sections[_step](context),
              const SizedBox(height: 28),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  if (editing)
                    FilledButton(
                      onPressed: _save,
                      child: const Text('Save changes'),
                    )
                  else ...[
                    if (_step < 2)
                      FilledButton(
                        onPressed: _next,
                        child: const Text('Continue'),
                      )
                    else
                      FilledButton(
                        onPressed: _save,
                        child: const Text('Create project'),
                      ),
                    OutlinedButton(
                      onPressed: _step == 0
                          ? () => context.go('/projects')
                          : () => setState(() => _step--),
                      child: Text(_step == 0 ? 'Cancel' : 'Back'),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
    final page = PageBody(
      title: editing ? 'App details' : _titles[_step],
      intro: editing
          ? 'Commands and files across the project use these values.'
          : 'Step ${_step + 1} of 3. You can change all of this later.',
      children: [Align(alignment: Alignment.topLeft, child: form)],
    );
    if (editing) return page;
    return Scaffold(
      appBar: AppBar(
        title: const Wordmark(),
        backgroundColor: Theme.of(context).colorScheme.surface,
        actions: const [ThemeToggle(), SizedBox(width: 12)],
      ),
      body: page,
    );
  }

  List<Widget> _appFields(BuildContext context) => [
    TextFormField(
      key: const ValueKey('name'),
      controller: _name,
      validator: Validators.appName,
      decoration: const InputDecoration(
        labelText: 'App name',
        helperText: 'What people see under the icon.',
      ),
    ),
    if (_old == null) ...[
      const SizedBox(height: 22),
      TextFormField(
        key: const ValueKey('publisher'),
        controller: _publisher,
        decoration: const InputDecoration(
          labelText: 'Your name or company',
          helperText: 'Used once, to suggest app IDs in the next step.',
        ),
      ),
    ],
    const SizedBox(height: 22),
    Text('Built with', style: Theme.of(context).textTheme.titleSmall),
    const SizedBox(height: 8),
    Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final f in Framework.values)
          ChoiceChip(
            label: Text(f.label),
            selected: _framework == f,
            onSelected: (_) => setState(() => _framework = f),
          ),
      ],
    ),
  ];

  List<Widget> _storeFields(BuildContext context) => [
    FormField<void>(
      key: const ValueKey('platforms'),
      validator: (_) =>
          _platforms.isEmpty ? 'Choose at least one store.' : null,
      builder: (field) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final p in AppPlatform.values)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text('${p.store} (${p.label})'),
              value: _platforms.contains(p),
              onChanged: (on) => setState(
                () => _platforms = on!
                    ? {..._platforms, p}
                    : _platforms.difference({p}),
              ),
            ),
          if (field.errorText case final error?)
            Text(
              error,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
        ],
      ),
    ),
    if (_platforms.contains(AppPlatform.android)) ...[
      const SizedBox(height: 16),
      TextFormField(
        key: const ValueKey('androidId'),
        controller: _androidId,
        validator: Validators.androidId,
        decoration: const InputDecoration(
          labelText: 'Android application ID',
          helperText: 'Permanent once you upload. Match it to your code.',
        ),
      ),
    ],
    if (_platforms.contains(AppPlatform.ios)) ...[
      const SizedBox(height: 22),
      TextFormField(
        key: const ValueKey('bundleId'),
        controller: _bundleId,
        validator: Validators.bundleId,
        decoration: const InputDecoration(
          labelText: 'iOS bundle ID',
          helperText: 'Often the same as the Android ID.',
        ),
      ),
    ],
  ];

  List<Widget> _versionFields(BuildContext context) => [
    TextFormField(
      key: const ValueKey('version'),
      controller: _version,
      validator: Validators.version,
      decoration: const InputDecoration(
        labelText: 'Version',
        helperText: 'Shown to users.',
      ),
    ),
    const SizedBox(height: 22),
    TextFormField(
      key: const ValueKey('build'),
      controller: _build,
      validator: Validators.buildNumber,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: const InputDecoration(
        labelText: 'Build number',
        helperText: 'Raise it by one for every upload.',
      ),
    ),
  ];
}
