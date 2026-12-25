import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/kolam.dart';
import '../../logo/presentation/app_icon.dart';
import '../../project/domain/project.dart';
import 'setup_cubit.dart';

/// The project as it looks so far.
class PreviewPanel extends StatelessWidget {
  const PreviewPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final project = context.watch<SetupCubit>().project;
    final t = context.tokens;
    final stores = [
      for (final store in Store.values)
        if (project.stores.contains(store)) store.label,
    ];
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: 'Your project so far',
      child: ColoredBox(
        color: t.lavender,
        child: Center(
          child: SingleChildScrollView(
            primary: false,
            padding: EdgeInsets.symmetric(
              vertical: 48,
              horizontal: context.fluid(0.04, 20, 64),
            ),
            child: Column(
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: SizedBox.square(
                    dimension: 300,
                    child: CustomPaint(
                      painter: _Keylines(t),
                      child: Center(
                        child: AppIcon(project: project, size: 200),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  project.name.isEmpty ? 'Your app' : project.name,
                  textAlign: TextAlign.center,
                  style: t.heading(30, height: 1.15),
                ),
                Text(
                  project.packageId,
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

class _Keylines extends CustomPainter {
  const _Keylines(this.tokens);

  final AppTokens tokens;

  @override
  void paint(Canvas canvas, Size size) {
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
  }

  @override
  bool shouldRepaint(_Keylines old) => false;
}
