import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

void showMessage(BuildContext context, String message) =>
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));

Future<void> openLink(BuildContext context, String url) async {
  final opened = await launchUrl(Uri.parse(url)).catchError((_) => false);
  if (!opened && context.mounted) {
    showMessage(context, 'Your browser blocked the page. Address: $url');
  }
}

/// White (or dark) panel on the tinted page ground.
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(24),
    this.color,
  });
  final Widget child;
  final EdgeInsets padding;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: color ?? scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: color == null
            ? BorderSide(color: scheme.outlineVariant)
            : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: padding, child: child),
    );
  }
}

/// Scrolling page body with a heading, an explanation and optional actions.
class PageBody extends StatelessWidget {
  const PageBody({
    super.key,
    required this.title,
    required this.intro,
    this.actions = const [],
    required this.children,
  });
  final String title;
  final String intro;
  final List<Widget> actions;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final side = MediaQuery.sizeOf(context).width < 600 ? 16.0 : 32.0;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(side, 28, side, 64),
      child: Align(
        alignment: Alignment.topLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(title, style: text.headlineLarge),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.topLeft,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 620),
                  child: Text(
                    intro,
                    style: text.bodyLarge!.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
              if (actions.isNotEmpty) ...[
                const SizedBox(height: 20),
                Wrap(spacing: 12, runSpacing: 12, children: actions),
              ],
              const SizedBox(height: 28),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}

/// Side by side when there is room, stacked when there is not.
class TwoPane extends StatelessWidget {
  const TwoPane({
    super.key,
    required this.first,
    required this.second,
    this.firstFlex = 1,
    this.secondFlex = 1,
    this.breakpoint = 760,
  });
  final Widget first;
  final Widget second;
  final int firstFlex;
  final int secondFlex;
  final double breakpoint;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => box.maxWidth < breakpoint
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [first, const SizedBox(height: 24), second],
          )
        : Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: firstFlex, child: first),
              const SizedBox(width: 24),
              Expanded(flex: secondFlex, child: second),
            ],
          ),
  );
}

/// Command or file contents with a copy button.
class CodeBlock extends StatelessWidget {
  const CodeBlock(this.code, {super.key});
  final String code;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.all(14),
              child: SelectableText(
                code,
                style: TextStyle(
                  fontFamily: 'Consolas',
                  fontFamilyFallback: const [
                    'Menlo',
                    'Roboto Mono',
                    'monospace',
                  ],
                  fontSize: 13,
                  height: 1.55,
                  color: scheme.onSurface,
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Copy',
            icon: const Icon(Icons.copy, size: 18),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: code));
              if (context.mounted) showMessage(context, 'Copied');
            },
          ),
        ],
      ),
    );
  }
}

/// One segment per task, so the strip shows how many steps are left.
class CountdownStrip extends StatelessWidget {
  const CountdownStrip({super.key, required this.done, required this.total});
  final int done;
  final int total;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: '$done of $total tasks done',
      child: Row(
        children: [
          for (var i = 0; i < total; i++)
            Expanded(
              child: AnimatedContainer(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 250),
                height: 14,
                margin: EdgeInsets.only(right: i == total - 1 ? 0 : 3),
                color: i < done
                    ? scheme.primary
                    : scheme.surfaceContainerHighest,
              ),
            ),
        ],
      ),
    );
  }
}

/// Swatches plus an exact hex value.
class ColorField extends StatefulWidget {
  const ColorField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });
  final String label;
  final int value;
  final ValueChanged<int> onChanged;

  static const swatches = {
    0xFF0F4F47: 'Pine',
    0xFFFFB81C: 'Marigold',
    0xFF1D4ED8: 'Blue',
    0xFFD6336C: 'Raspberry',
    0xFFE8590C: 'Orange',
    0xFF5B2A86: 'Plum',
    0xFF12302B: 'Ink',
    0xFFFFFFFF: 'White',
  };

  static String toHex(int argb) =>
      (argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase();

  static int? parseHex(String text) {
    final hex = text.trim().replaceFirst('#', '');
    if (!RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(hex)) return null;
    return 0xFF000000 | int.parse(hex, radix: 16);
  }

  @override
  State<ColorField> createState() => _ColorFieldState();
}

class _ColorFieldState extends State<ColorField> {
  late final _hex = TextEditingController(text: ColorField.toHex(widget.value));

  @override
  void didUpdateWidget(ColorField old) {
    super.didUpdateWidget(old);
    if (ColorField.parseHex(_hex.text) != widget.value) {
      _hex.text = ColorField.toHex(widget.value);
    }
  }

  @override
  void dispose() {
    _hex.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.label, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final MapEntry(key: color, value: name)
                in ColorField.swatches.entries)
              Semantics(
                button: true,
                selected: color == widget.value,
                label: '${widget.label}: $name',
                child: Tooltip(
                  message: name,
                  excludeFromSemantics: true,
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => widget.onChanged(color),
                    child: Container(
                      width: 36,
                      height: 36,
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          width: 2,
                          color: color == widget.value
                              ? scheme.primary
                              : Colors.transparent,
                        ),
                      ),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(color),
                          border: Border.all(color: scheme.outline),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            SizedBox(
              width: 112,
              child: TextField(
                controller: _hex,
                decoration: const InputDecoration(
                  prefixText: '#',
                  isDense: true,
                  labelText: 'Hex',
                ),
                inputFormatters: [LengthLimitingTextInputFormatter(7)],
                onChanged: (v) {
                  final parsed = ColorField.parseHex(v);
                  if (parsed != null) widget.onChanged(parsed);
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}
