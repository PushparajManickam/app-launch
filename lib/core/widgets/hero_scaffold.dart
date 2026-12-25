import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'brand.dart';
import 'heading.dart';

/// Brand header over a lavender page with one headline.
class HeroScaffold extends StatelessWidget {
  const HeroScaffold({
    super.key,
    required this.headline,
    required this.message,
    this.action,
  });

  final String headline;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.tokens.lavender,
      body: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1240),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 88),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Align(alignment: Alignment.centerLeft, child: Brand()),
                  const SizedBox(height: 68),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 760),
                      child: Heading(
                        headline,
                        level: 1,
                        style: context.tokens.heading(
                          context.fluid(0.054, 44, 78),
                          weight: FontWeight.w700,
                          height: 1,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  Text(
                    message,
                    style: context.text.bodyLarge!.copyWith(
                      fontSize: 20,
                      color: context.tokens.inkSoft,
                    ),
                  ),
                  if (action case final action?) ...[
                    const SizedBox(height: 28),
                    Align(alignment: Alignment.centerLeft, child: action),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
