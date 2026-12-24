import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/store_specs.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/models/icon_design.dart';
import '../../shared/widgets/app_shell.dart';
import '../../shared/widgets/common.dart';
import '../branding/icon_painter.dart';

const _heroInk = Color(0xFFF1F7F5);
const _repo = 'https://github.com/PushparajManickam/app-launch';

class LandingPage extends StatefulWidget {
  const LandingPage({super.key});

  @override
  State<LandingPage> createState() => _LandingPageState();
}

class _LandingPageState extends State<LandingPage> {
  final _steps = GlobalKey();
  final _tools = GlobalKey();
  final _questions = GlobalKey();

  void _scrollTo(GlobalKey key) => Scrollable.ensureVisible(
    key.currentContext!,
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 400),
    curve: Curves.easeInOut,
  );

  @override
  Widget build(BuildContext context) {
    final links = {
      'How it works': _steps,
      'Tools': _tools,
      'Questions': _questions,
    };
    final wide = MediaQuery.sizeOf(context).width >= 1000;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Palette.pine,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        toolbarHeight: 72,
        titleSpacing: wide ? 32 : 12,
        title: const Wordmark(color: _heroInk),
        actions: [
          if (wide)
            for (final MapEntry(key: label, value: target) in links.entries)
              TextButton(
                style: TextButton.styleFrom(foregroundColor: _heroInk),
                onPressed: () => _scrollTo(target),
                child: Text(label),
              ),
          const ThemeToggle(color: _heroInk),
          if (wide) ...[
            const SizedBox(width: 8),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: _heroInk,
                side: const BorderSide(color: Color(0xFF7FA79F)),
              ),
              onPressed: () => context.go('/projects'),
              child: const Text('Your apps'),
            ),
          ] else
            PopupMenuButton<VoidCallback>(
              tooltip: 'Menu',
              iconColor: _heroInk,
              icon: const Icon(Icons.menu),
              onSelected: (go) => go(),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: () => context.go('/projects'),
                  child: const Text('Your apps'),
                ),
                for (final MapEntry(key: label, value: target) in links.entries)
                  PopupMenuItem(
                    value: () => _scrollTo(target),
                    child: Text(label),
                  ),
              ],
            ),
          SizedBox(width: wide ? 32 : 8),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _Hero(),
            _Section(key: _steps, child: const _Steps()),
            _Section(
              key: _tools,
              color: Theme.of(context).colorScheme.surface,
              child: const _Tools(),
            ),
            _Section(key: _questions, child: const _Questions()),
            const _Footer(),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({super.key, required this.child, this.color, this.pad = 88});
  final Widget child;
  final Color? color;
  final double pad;

  @override
  Widget build(BuildContext context) {
    final phone = MediaQuery.sizeOf(context).width < 600;
    return ColoredBox(
      color: color ?? Colors.transparent,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: phone ? 20 : 40,
          vertical: phone ? pad * 0.6 : pad,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1160),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// The hero is a working icon maker; what you try carries into your project.
class _Hero extends StatefulWidget {
  const _Hero();

  @override
  State<_Hero> createState() => _HeroState();
}

class _HeroState extends State<_Hero> {
  static const _colors = {
    0xFFFFB81C: 'Marigold',
    0xFFD6336C: 'Raspberry',
    0xFF1D4ED8: 'Blue',
    0xFF5B2A86: 'Plum',
    0xFFE8590C: 'Orange',
  };
  final _name = TextEditingController(text: 'Trailmix');
  int _color = _colors.keys.first;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  IconDesign get _design => IconDesign.forName(_name.text, background: _color);

  void _start() => context.go(
    Uri(
      path: '/projects/new',
      queryParameters: {
        'name': _name.text.trim(),
        'color': ColorField.toHex(_color),
      },
    ).toString(),
  );

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final width = MediaQuery.sizeOf(context).width;
    final headline = width < 600
        ? text.displaySmall!
        : width < 1100
        ? text.displayMedium!
        : text.displayLarge!;
    return _Section(
      color: Palette.pine,
      pad: 72,
      child: TwoPane(
        breakpoint: 860,
        firstFlex: 6,
        secondFlex: 5,
        first: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(
                'Get your first app into both stores',
                style: headline.copyWith(color: _heroInk),
              ),
            ),
            const SizedBox(height: 20),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: Text(
                'AppLaunch turns releasing on Google Play and the App Store '
                'into a checklist. It makes your icons and screenshots, fills '
                'in the commands, and checks files before the stores do.',
                style: text.bodyLarge!.copyWith(color: const Color(0xFFC9DDD8)),
              ),
            ),
            const SizedBox(height: 32),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: Palette.marigold,
                    foregroundColor: Palette.onMarigold,
                  ),
                  onPressed: _start,
                  child: const Text('Start a project'),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              'Free and open source. No account needed.',
              style: text.bodyMedium!.copyWith(color: const Color(0xFFC9DDD8)),
            ),
          ],
        ),
        second: _demo(context),
      ),
    );
  }

  Widget _demo(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    final name = _name.text.trim().isEmpty ? 'Your app' : _name.text.trim();
    return Panel(
      color: theme.colorScheme.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Name your app'),
            inputFormatters: [
              LengthLimitingTextInputFormatter(StoreLimits.playTitle),
            ],
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              for (final MapEntry(key: color, value: label) in _colors.entries)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Semantics(
                    button: true,
                    selected: color == _color,
                    label: '$label icon',
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => setState(() => _color = color),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(color),
                          border: Border.all(
                            width: 3,
                            strokeAlign: BorderSide.strokeAlignOutside,
                            color: color == _color
                                ? theme.colorScheme.onSurface
                                : Colors.transparent,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              IconPreview(design: _design, size: 104),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: text.headlineSmall),
                    Text('Your listing starts here', style: text.bodyMedium),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Divider(),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final mask in IconMask.values)
                Flexible(
                  child: Column(
                    children: [
                      IconPreview(design: _design, size: 52, mask: mask),
                      const SizedBox(height: 8),
                      Text(
                        mask.label,
                        style: text.labelSmall,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Steps extends StatelessWidget {
  const _Steps();

  static const _items = [
    ('Prepare', 'Set up developer accounts, app IDs and permissions.'),
    ('Brand', 'Design an icon and turn screenshots into store images.'),
    ('Build', 'Sign your app and build it with commands made for it.'),
    ('Validate', 'Check image sizes and store text before you upload.'),
    ('Publish', 'Finish the forms each store requires, then submit.'),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Five stages, one list', style: text.headlineLarge),
        const SizedBox(height: 32),
        LayoutBuilder(
          builder: (context, box) {
            final row = box.maxWidth >= 900;
            final items = [
              for (final (i, (title, body)) in _items.indexed)
                Container(
                  padding: const EdgeInsets.fromLTRB(0, 18, 20, 18),
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(
                        width: 6,
                        color: i == _items.length - 1
                            ? Palette.marigold
                            : theme.colorScheme.primary,
                      ),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${i + 1}. $title', style: text.titleLarge),
                      const SizedBox(height: 8),
                      Text(body),
                    ],
                  ),
                ),
            ];
            return row
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final (i, item) in items.indexed) ...[
                        if (i > 0) const SizedBox(width: 6),
                        Expanded(child: item),
                      ],
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: items,
                  );
          },
        ),
      ],
    );
  }
}

class _Tools extends StatelessWidget {
  const _Tools();

  static const _items = [
    (
      Icons.apps,
      'Icon studio',
      'Letters, a symbol or your own logo. Download Android adaptive icons, '
          'the iOS icon set and store icons in one zip.',
    ),
    (
      Icons.phone_iphone,
      'Screenshot studio',
      'Add captions and a device frame, then export the exact pixel sizes '
          'for phones and tablets.',
    ),
    (
      Icons.rule,
      'Asset validator',
      'Find wrong sizes, transparency and oversized files, with the fix for '
          'each one.',
    ),
    (
      Icons.checklist,
      'Release readiness',
      'See how many tasks are left for each store and which to do next.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    return TwoPane(
      firstFlex: 4,
      secondFlex: 7,
      first: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'The tools you would otherwise hunt for',
            style: text.headlineLarge,
          ),
          const SizedBox(height: 16),
          Text(
            'Everything runs in your browser. Your images and project details '
            'are not uploaded.',
            style: text.bodyLarge,
          ),
        ],
      ),
      second: Column(
        children: [
          for (final (i, (icon, title, body)) in _items.indexed) ...[
            if (i > 0) const Divider(height: 40),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 28, color: theme.colorScheme.primary),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: text.titleLarge),
                      const SizedBox(height: 4),
                      Text(body),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Questions extends StatelessWidget {
  const _Questions();

  static const _items = {
    'Does AppLaunch upload my app for me?':
        'No. You upload in Play Console and App Store Connect. AppLaunch gets '
        'every file, form and command ready first.',
    'Which kinds of apps does it support?':
        'Flutter, React Native, and native Kotlin or Swift apps. Commands '
        'change to match your choice.',
    'Do I need to pay the stores?':
        'Yes. Google charges a one-time registration fee and Apple charges a '
        'yearly membership. AppLaunch itself is free.',
    'Where is my work saved?':
        'In this browser. Clearing site data removes it, and it does not sync '
        'to other devices. AppLaunch never asks for signing passwords.',
  };

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return TwoPane(
      firstFlex: 4,
      secondFlex: 7,
      first: Text('Questions people ask first', style: text.headlineLarge),
      second: Column(
        children: [
          for (final MapEntry(key: q, value: a) in _items.entries)
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: const EdgeInsets.only(bottom: 16),
              expandedCrossAxisAlignment: CrossAxisAlignment.start,
              title: Text(q, style: text.titleMedium),
              children: [Text(a)],
            ),
        ],
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) => _Section(
    color: Palette.pineDeep,
    pad: 40,
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 24,
      runSpacing: 16,
      children: [
        const Wordmark(color: _heroInk),
        const Text(
          'Not affiliated with Google or Apple. Check store rules '
          'before you submit.',
          style: TextStyle(color: Color(0xFFC9DDD8)),
        ),
        TextButton(
          style: TextButton.styleFrom(foregroundColor: _heroInk),
          onPressed: () => openLink(context, _repo),
          child: const Text('Source code'),
        ),
      ],
    ),
  );
}
