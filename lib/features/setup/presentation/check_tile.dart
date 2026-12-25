import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';

/// A checkbox row. With a [subtitle] it is drawn as a bordered card.
class CheckTile extends StatefulWidget {
  const CheckTile({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final bool value;
  final VoidCallback onChanged;

  @override
  State<CheckTile> createState() => _CheckTileState();
}

class _CheckTileState extends State<CheckTile> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final card = widget.subtitle != null;
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onFocusChange: (focused) => setState(() => _focused = focused),
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: ShapeDecoration(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(card ? 18 : 8),
            side: _focused
                ? BorderSide(color: t.lavenderMid, width: 3, strokeAlign: 2)
                : BorderSide.none,
          ),
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: card ? BorderRadius.circular(18) : null,
            border: card
                ? Border.all(color: t.lavenderStrong, width: 2)
                : Border(bottom: BorderSide(color: t.lavender)),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: CheckboxListTile(
              value: widget.value,
              onChanged: (_) => widget.onChanged(),
              controlAffinity: ListTileControlAffinity.leading,
              checkboxScaleFactor: 24 / 18,
              contentPadding: card
                  ? const EdgeInsets.symmetric(horizontal: 14, vertical: 12)
                  : EdgeInsets.zero,
              title: Text(
                widget.title,
                style: card
                    ? context.text.titleMedium!.copyWith(fontSize: 19)
                    : context.text.bodyLarge!.copyWith(fontSize: 18),
              ),
              subtitle: card
                  ? Text(
                      widget.subtitle!,
                      style: context.text.bodyLarge!.copyWith(color: t.muted),
                    )
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}
