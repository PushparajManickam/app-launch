import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/services/file_service.dart';
import '../../core/services/projects.dart';
import '../../core/services/readiness.dart';
import '../../core/utils/validators.dart';
import '../../shared/models/app_project.dart';
import '../../shared/models/store_listing.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/phase_checklist.dart';
import 'listing_exporter.dart';

class StorePublishingPage extends ConsumerWidget {
  const StorePublishingPage({super.key, required this.project});
  final AppProject project;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final files = buildListingFiles(project);
    final text = Theme.of(context).textTheme;
    return PageBody(
      title: 'Store publishing',
      intro:
          'Write your store text once, then work through each store’s '
          'checklist.',
      actions: [
        OutlinedButton.icon(
          onPressed: files.isEmpty
              ? null
              : () async {
                  await ref
                      .read(fileServiceProvider)
                      .saveZip('${slug(project.name)}-store-text.zip', files);
                  if (context.mounted) {
                    showMessage(context, 'Downloaded ${files.length} files');
                  }
                },
          icon: const Icon(Icons.download, size: 20),
          label: const Text('Download for fastlane'),
        ),
      ],
      children: [
        Text('Store text', style: text.headlineSmall),
        const SizedBox(height: 12),
        _ListingForm(project: project),
        const SizedBox(height: 40),
        for (final platform in AppPlatform.values)
          if (project.targets(platform))
            for (final phase in phasesFor(platform))
              if (phase.publishing)
                PhaseChecklist(project: project, phase: phase),
      ],
    );
  }
}

class _ListingForm extends ConsumerWidget {
  const _ListingForm({required this.project});
  final AppProject project;

  static const _hints = {
    ListingField.title: 'Used by both stores.',
    ListingField.shortDescription:
        'Google Play shows this first. Say what the app does.',
    ListingField.subtitle: 'App Store only, shown under the name. Optional.',
    ListingField.promo:
        'App Store only. You can change it without a new version. Optional.',
    ListingField.description:
        'Used by both stores. Put the main benefit in the first two lines.',
    ListingField.keywords:
        'App Store only. Separate with commas and no spaces. Counted in '
        'bytes, so accented letters use more.',
    ListingField.privacyUrl: 'Must be a public page.',
    ListingField.supportUrl: 'App Store only. Where users can get help.',
  };

  static const _iosOnly = {
    ListingField.subtitle,
    ListingField.promo,
    ListingField.keywords,
    ListingField.supportUrl,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final fields = [
      for (final f in ListingField.values)
        if (!(_iosOnly.contains(f) && !project.targets(AppPlatform.ios)) &&
            !(f == ListingField.shortDescription &&
                !project.targets(AppPlatform.android)))
          f,
    ];
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, f) in fields.indexed) ...[
            if (i > 0) const SizedBox(height: 22),
            TextFormField(
              key: ValueKey('${project.id}/${f.name}'),
              initialValue: project.listing[f],
              minLines: f == ListingField.description ? 6 : 1,
              maxLines: f == ListingField.description ? 14 : 2,
              decoration: InputDecoration(
                labelText: f.label,
                helperText: _hints[f],
                alignLabelWithHint: true,
                errorText: project.listing[f].isEmpty
                    ? null
                    : project.listing.problem(f),
                counter: f.limit == null
                    ? null
                    : Text(
                        '${project.listing.lengthOf(f)} / ${f.limit}',
                        style: Theme.of(context).textTheme.labelMedium!
                            .copyWith(
                              color: project.listing.lengthOf(f) > f.limit!
                                  ? scheme.error
                                  : scheme.onSurfaceVariant,
                            ),
                      ),
              ),
              onChanged: (v) => ref
                  .read(projectsProvider.notifier)
                  .edit(
                    project.id,
                    (p) => p.copyWith(listing: p.listing.set(f, v)),
                  ),
            ),
          ],
        ],
      ),
    );
  }
}
