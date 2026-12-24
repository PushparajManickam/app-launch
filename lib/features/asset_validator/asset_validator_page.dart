import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/services/file_service.dart';
import '../../shared/widgets/common.dart';
import 'asset_rules.dart';

class CheckedAsset {
  const CheckedAsset(this.name, this.bytes, this.facts, this.kind);
  final String name;
  final Uint8List bytes;
  final ImageFacts? facts;
  final AssetKind kind;
}

final checkedAssetsProvider =
    NotifierProvider.family<CheckedAssetsNotifier, List<CheckedAsset>, String>(
      (projectId) => CheckedAssetsNotifier(),
    );

class CheckedAssetsNotifier extends Notifier<List<CheckedAsset>> {
  @override
  List<CheckedAsset> build() => const [];

  void addFiles(List<PickedFile> files) => state = [
    for (final f in files)
      if (ImageFacts.read(f.bytes) case final facts)
        CheckedAsset(
          f.name,
          f.bytes,
          facts,
          facts == null ? AssetKind.playIcon : guessKind(facts),
        ),
    ...state,
  ];

  void setKind(int index, AssetKind kind) => state = [
    for (final (i, a) in state.indexed)
      i == index ? CheckedAsset(a.name, a.bytes, a.facts, kind) : a,
  ];

  void clear() => state = const [];
}

class AssetValidatorPage extends ConsumerWidget {
  const AssetValidatorPage({super.key, required this.projectId});
  final String projectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final assets = ref.watch(checkedAssetsProvider(projectId));
    final failing = assets
        .where(
          (a) =>
              a.facts == null ||
              overall(validateAsset(a.facts!, a.kind)) == Verdict.fail,
        )
        .length;
    return PageBody(
      title: 'Asset validator',
      intro:
          'Check icons and screenshots against store rules before you '
          'upload them. Files are read in your browser and never leave it.',
      actions: [
        FilledButton.icon(
          onPressed: () async {
            final files = await ref.read(fileServiceProvider).pickImages();
            if (context.mounted) {
              ref
                  .read(checkedAssetsProvider(projectId).notifier)
                  .addFiles(files);
            }
          },
          icon: const Icon(Icons.upload_file, size: 20),
          label: const Text('Choose images'),
        ),
        if (assets.isNotEmpty)
          OutlinedButton(
            onPressed: ref
                .read(checkedAssetsProvider(projectId).notifier)
                .clear,
            child: const Text('Clear results'),
          ),
      ],
      children: [
        if (assets.isEmpty)
          const Panel(
            child: Text(
              'Choose one or more images. AppLaunch guesses what '
              'each one is for from its size, and you can change that.',
            ),
          )
        else ...[
          Text(
            failing == 0
                ? 'No rejections expected for ${assets.length} '
                      '${assets.length == 1 ? 'file' : 'files'}'
                : '$failing of ${assets.length} would be rejected',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 16),
          for (final (i, asset) in assets.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: _AssetCard(
                asset: asset,
                onKind: (kind) => ref
                    .read(checkedAssetsProvider(projectId).notifier)
                    .setKind(i, kind),
              ),
            ),
        ],
      ],
    );
  }
}

class _AssetCard extends StatelessWidget {
  const _AssetCard({required this.asset, required this.onKind});
  final CheckedAsset asset;
  final ValueChanged<AssetKind> onKind;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final facts = asset.facts;
    if (facts == null) {
      return Panel(
        child: _line(context, (
          verdict: Verdict.fail,
          message:
              '${asset.name} is not a readable image. Export it '
              'again as PNG or JPEG.',
        )),
      );
    }
    final checks = validateAsset(facts, asset.kind);
    return Panel(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 72,
            height: 96,
            child: Image.memory(
              asset.bytes,
              fit: BoxFit.contain,
              cacheWidth: 144,
              excludeFromSemantics: true,
              errorBuilder: (_, _, _) =>
                  const Icon(Icons.broken_image_outlined),
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(asset.name, style: theme.textTheme.titleMedium),
                DropdownButton<AssetKind>(
                  isExpanded: true,
                  value: asset.kind,
                  items: [
                    for (final k in AssetKind.values)
                      DropdownMenuItem(value: k, child: Text(k.label)),
                  ],
                  onChanged: (k) => onKind(k!),
                ),
                const SizedBox(height: 8),
                for (final c in checks) _line(context, c),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static Widget _line(BuildContext context, Check c) {
    final scheme = Theme.of(context).colorScheme;
    final (icon, color, label) = switch (c.verdict) {
      Verdict.pass => (Icons.check_circle, scheme.primary, 'Pass'),
      Verdict.warning => (
        Icons.warning_amber,
        scheme.onSurfaceVariant,
        'Warning',
      ),
      Verdict.fail => (Icons.cancel, scheme.error, 'Fail'),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: color, semanticLabel: label),
          const SizedBox(width: 10),
          Expanded(child: Text(c.message)),
        ],
      ),
    );
  }
}
