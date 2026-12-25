import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/kolam.dart';
import '../../project/domain/project.dart';
import 'setup_cubit.dart';

/// The project as it looks so far.
class PreviewPanel extends StatelessWidget {
  const PreviewPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<SetupCubit>().state;
    final t = context.tokens;
    final name = state.name.trim();
    final stores = [
      for (final store in Store.values)
        if (state.stores.contains(store)) store.label,
    ];
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: 'Your project so far',
      child: ColoredBox(
        color: t.lavender,
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              vertical: 48,
              horizontal: context.fluid(0.04, 20, 64),
            ),
            child: Column(
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 300),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: CustomPaint(
                      painter: _InitialsIcon(t, initialsOf(name)),
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  name.isEmpty ? 'Your app' : name,
                  textAlign: TextAlign.center,
                  style: t.heading(30, height: 1.15),
                ),
                Text(
                  state.packageId,
                  textAlign: TextAlign.center,
                  style: context.text.bodyLarge!.copyWith(color: t.inkSoft),
                ),
                const SizedBox(height: 28),
                Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 16,
                    horizontal: 22,
                  ),
                  decoration: BoxDecoration(
                    color: t.surface,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    stores.isEmpty
                        ? 'Pick at least one store'
                        : 'Publishing to ${stores.join(' and ')}',
                    textAlign: TextAlign.center,
                    style: context.text.bodyLarge!.copyWith(color: t.inkSoft),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InitialsIcon extends CustomPainter {
  const _InitialsIcon(this.tokens, this.initials);

  final AppTokens tokens;
  final String initials;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 300);
    const frame = Rect.fromLTRB(2, 2, 298, 298);
    canvas.drawRect(frame, Paint()..color = tokens.lavenderPale);
    final guides = Path()
      ..addPolygon([frame.topLeft, frame.bottomRight], false)
      ..addPolygon([frame.topRight, frame.bottomLeft], false)
      ..addPolygon([frame.topCenter, frame.bottomCenter], false)
      ..addPolygon([frame.centerLeft, frame.centerRight], false);
    canvas.drawPath(guides, strokePaint(tokens.lavenderStrong, 1.5));
    paintDashed(
      canvas,
      Path()..addRect(frame),
      strokePaint(tokens.lilac, 2)..strokeCap = StrokeCap.butt,
      7,
      6,
    );
    canvas.drawRRect(
      RRect.fromLTRBR(50, 50, 250, 250, const Radius.circular(54)),
      Paint()..color = tokens.violet,
    );
    final text = TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
        text: initials,
        style: tokens.heading(
          100,
          weight: FontWeight.w700,
          color: tokens.surface,
        ),
      ),
    )..layout();
    text.paint(canvas, Offset(150 - text.width / 2, 150 - text.height / 2));
    text.dispose();
  }

  @override
  bool shouldRepaint(_InitialsIcon old) => old.initials != initials;
}
