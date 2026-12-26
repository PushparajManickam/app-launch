import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'selectable.dart';

/// A few choices in one bar, of which one is [selected].
class Segments<T> extends StatelessWidget {
  const Segments({
    super.key,
    required this.labels,
    required this.selected,
    required this.onPicked,
  });

  final Map<T, String> labels;
  final T selected;
  final ValueChanged<T> onPicked;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: t.lavenderTint,
        borderRadius: BorderRadius.circular(t.controlRadius),
      ),
      child: Wrap(
        children: [
          for (final MapEntry(key: value, value: label) in labels.entries)
            Selectable(
              selected: value == selected,
              child: TextButton(
                onPressed: () => onPicked(value),
                style: t
                    .plainLink(
                      context.text.bodyMedium!.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      t.violetDark,
                    )
                    .copyWith(
                      padding: const WidgetStatePropertyAll(
                        EdgeInsets.symmetric(horizontal: 20),
                      ),
                      backgroundColor: WidgetStatePropertyAll(
                        value == selected ? t.surface : null,
                      ),
                    ),
                child: Text(label),
              ),
            ),
        ],
      ),
    );
  }
}
