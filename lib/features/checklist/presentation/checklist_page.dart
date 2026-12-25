import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/check_tile.dart';
import '../../../core/widgets/heading.dart';
import '../../../core/widgets/progress_cell.dart';
import '../../dashboard/domain/readiness.dart';
import '../../project/domain/project.dart';
import '../../project/presentation/save_project.dart';
import '../../project/presentation/workspace_page.dart';
import '../domain/listing_items.dart';
import 'listing_fields.dart';

class ChecklistPage extends StatelessWidget {
  const ChecklistPage({super.key});

  @override
  Widget build(BuildContext context) => WorkspacePage(
    route: Routes.checklist,
    storeLabels: {for (final store in Store.values) store: store.label},
    title: (_, _) => 'Publishing checklist',
    summary: (project, store) {
      final items = listingItems(store, project);
      final done = items.where((i) => i.isDone(project)).length;
      return '$done of ${items.length} listing items done for '
          '${store.inSentence}';
    },
    content: (project, store) {
      final items = listingItems(store, project);
      return LayoutBuilder(
        builder: (context, box) {
          final list = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ListingFields(key: ValueKey(store), store: store),
              const SizedBox(height: 20),
              for (final item in items)
                CheckTile(
                  title: item.title,
                  subtitle: item.problem ?? item.help,
                  value: item.isDone(project),
                  onChanged: item.problem != null
                      ? null
                      : () => context.saveProject(project.toggled(item.id)),
                ),
            ],
          );
          final summary = _Summary(
            items: items,
            done: [for (final item in items) item.isDone(project)],
          );
          return box.maxWidth < 648
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 32,
                  children: [list, summary],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 48,
                  children: [
                    Expanded(flex: 3, child: list),
                    Expanded(flex: 2, child: summary),
                  ],
                );
        },
      );
    },
  );
}

class _Summary extends StatelessWidget {
  const _Summary({required this.items, required this.done});

  final List<ListingItem> items;
  final List<bool> done;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final next = done.indexOf(false);
    return Container(
      padding: const EdgeInsets.all(30),
      decoration: BoxDecoration(
        color: t.lavender,
        borderRadius: BorderRadius.circular(t.panelRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 18,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 260),
              child: GridView.count(
                crossAxisCount: 4,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                shrinkWrap: true,
                primary: false,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  for (final cell in done) ProgressCell(done: cell, radius: 16),
                ],
              ),
            ),
          ),
          Heading(
            next < 0 ? 'Listing complete' : nextUp(items[next].title),
            level: 2,
            style: t.heading(28),
          ),
          Text(
            next < 0
                ? 'Check the overview for any files or build steps that still '
                      'need work.'
                : 'Once all ${items.length} are ticked, see what else is left '
                      'before review.',
            style: context.text.bodyLarge!.copyWith(color: t.inkSoft),
          ),
          FilledButton(
            onPressed: () => context.go(Routes.overview),
            child: const Text(
              'See overall readiness',
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}
