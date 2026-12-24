import '../../../core/store_limits.dart';
import '../../checklist/domain/listing_items.dart';
import '../../project/domain/image_facts.dart';
import '../../project/domain/project.dart';
import '../../project/domain/screenshots.dart';
import '../../screenshots/domain/screenshot_rules.dart';
import 'image_rules.dart';

/// One row of the validator. [fix] is null when it passes.
typedef AssetCheck = ({String asset, Store store, String found, String? fix});

List<AssetCheck> assetChecks(Store store, Project project) {
  AssetCheck image(String asset, ImageKind kind) {
    final facts = project.images[kind];
    final fixes = facts == null ? const <String>[] : kind.fixes(facts);
    return (
      asset: asset,
      store: store,
      found: facts == null ? 'No file checked' : kind.describe(facts),
      fix: facts == null
          ? kind == ImageKind.featureGraphic
                ? 'Check your image above'
                : 'Export the icon set, or check your own'
          : fixes.isEmpty
          ? null
          : fixes.join(' '),
    );
  }

  AssetCheck text(String asset, String text, int limit, {bool bytes = false}) {
    final unit = bytes ? 'byte' : 'character';
    final count = bytes ? byteCount(text) : characterCount(text);
    return (
      asset: asset,
      store: store,
      found: '$count of $limit ${unit}s',
      fix: text.trim().isEmpty
          ? 'Fill it in on the checklist'
          : tooLong(count, limit, unit),
    );
  }

  // The app never sees the build, so these follow the release guide.
  AssetCheck steps(
    String asset,
    Set<String> ids,
    String found,
    String missing,
    String fix,
  ) {
    final done = project.done.containsAll(ids);
    return (
      asset: asset,
      store: store,
      found: done ? found : missing,
      fix: done ? null : fix,
    );
  }

  AssetCheck screenshots(String asset, ScreenshotSize size) {
    final set = project.screenshots;
    final ready = set.readyAt(size).length;
    final exported = set.exportedAt(size);
    final needed = size.neededBy(set);
    return (
      asset: asset,
      store: store,
      found: !needed
          ? 'Not needed'
          : exported > 0
          ? '$exported at ${size.sizeText}'
          : ready > 0
          ? '$ready not exported yet'
          : 'None',
      fix: !needed || exported >= size.least
          ? null
          : ready >= size.least
          ? 'Export them in the screenshot studio'
          : size == ScreenshotSize.ipad
          ? 'Add at least ${size.least}, or say that the app is for iPhone only'
          : 'Add at least ${size.least}',
    );
  }

  return switch (store) {
    Store.googlePlay => [
      image('Feature graphic', ImageKind.featureGraphic),
      image('Store icon', ImageKind.playIcon),
      screenshots('Phone screenshots', ScreenshotSize.playPhone),
      text('App name', project.name, PlayLimits.appName.value),
      text(
        'Short description',
        project.shortDescription,
        PlayLimits.shortDescription.value,
      ),
      steps(
        'App bundle',
        {'android.gradle', 'android.bundle'},
        'Marked as signed and built',
        'Not built yet',
        'Finish the signing and bundle steps',
      ),
    ],
    Store.appStore => [
      image('Store icon', ImageKind.appStoreIcon),
      screenshots('iPhone 6.9 inch screenshots', ScreenshotSize.iphone),
      screenshots('iPad 13 inch screenshots', ScreenshotSize.ipad),
      text('App name', project.name, AppStoreLimits.appName.value),
      text('Subtitle', project.subtitle, AppStoreLimits.subtitle.value),
      text(
        'Keywords',
        project.keywords,
        AppStoreLimits.keywordBytes.value,
        bytes: true,
      ),
      steps(
        'Version number',
        {'ios.version'},
        'Marked as set',
        'Not set yet',
        'Finish the version step',
      ),
    ],
  };
}
