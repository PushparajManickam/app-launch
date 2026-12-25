import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/section.dart';
import '../../../core/widgets/selectable.dart';
import '../domain/backdrop.dart';

/// The background colours of a studio. Each studio has its own shades.
class BackgroundPicker extends StatelessWidget {
  const BackgroundPicker({
    super.key,
    required this.selected,
    required this.colourOf,
    required this.onPicked,
  });

  final Backdrop selected;
  final Color Function(Backdrop backdrop) colourOf;
  final ValueChanged<Backdrop> onPicked;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        ExcludeSemantics(
          child: Text('Background', style: context.text.titleMedium),
        ),
        Section(
          label: 'Background',
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final backdrop in Backdrop.values)
                Selectable(
                  selected: backdrop == selected,
                  label: backdrop.label,
                  child: SizedBox.square(
                    dimension: 52,
                    child: TextButton(
                      onPressed: () => onPicked(backdrop),
                      style: ButtonStyle(
                        backgroundColor: WidgetStatePropertyAll(
                          colourOf(backdrop),
                        ),
                        shape: t.controlShape(
                          radius: 15,
                          picked: backdrop == selected,
                        ),
                        side: WidgetStatePropertyAll(
                          BorderSide(color: t.lavenderMid),
                        ),
                      ),
                      child: const SizedBox(),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
