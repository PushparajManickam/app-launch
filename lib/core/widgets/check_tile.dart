import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// A checkbox row, or a bordered card. Without [onChanged] it is disabled.
class CheckTile extends StatefulWidget {
  const CheckTile({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.card = false,
  });

  final String title;
  final String? subtitle;
  final bool card;
  final bool value;
  final VoidCallback? onChanged;

  @override
  State<CheckTile> createState() => _CheckTileState();
}

class _CheckTileState extends State<CheckTile> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final card = widget.card;
    final onChanged = widget.onChanged;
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
              onChanged: onChanged == null ? null : (_) => onChanged(),
              controlAffinity: ListTileControlAffinity.leading,
              checkboxScaleFactor: 24 / 18,
              contentPadding: card
                  ? const EdgeInsets.symmetric(horizontal: 14, vertical: 12)
                  : EdgeInsets.zero,
              title: Text(
                widget.title,
                style: context.text.bodyLarge!.copyWith(
                  fontSize: card ? 19 : 18,
                  fontWeight: widget.subtitle == null ? null : FontWeight.w600,
                ),
              ),
              subtitle: widget.subtitle != null
                  ? Text(
                      widget.subtitle!,
                      style:
                          (card
                                  ? context.text.bodyLarge!
                                  : context.text.bodyMedium!)
                              .copyWith(color: t.muted),
                    )
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}
