import '../../../core/store_limits.dart';
import '../../project/domain/image_facts.dart';
import '../../project/domain/project.dart';

extension ImageRules on ImageKind {
  Store get store =>
      this == ImageKind.appStoreIcon ? Store.appStore : Store.googlePlay;

  String get label => switch (this) {
    ImageKind.playIcon => 'Google Play icon',
    ImageKind.appStoreIcon => 'App Store icon',
    ImageKind.featureGraphic => 'Feature graphic',
  };

  PixelSize get size => switch (this) {
    ImageKind.playIcon => PlayLimits.icon.value,
    ImageKind.appStoreIcon => AppStoreLimits.icon.value,
    ImageKind.featureGraphic => PlayLimits.featureGraphic.value,
  };

  String get sizeText => '${size.width} × ${size.height}';

  /// Google Play accepts transparency in an icon. The other images need none.
  bool get _solid => this != ImageKind.playIcon;

  String describe(ImageFacts image) =>
      '${image.width} × ${image.height} px, ${(image.bytes / 1024).ceil()} KB'
      '${_solid && image.alpha ? ', with transparency' : ''}';

  /// What to change before the store accepts the file. Empty if it passes.
  List<String> fixes(ImageFacts image) => [
    if (image.width != size.width || image.height != size.height)
      'Make it $sizeText px.',
    if (this != ImageKind.featureGraphic && !image.png) 'Save it as a PNG.',
    if (_solid && image.alpha)
      'Save it without transparency (no alpha channel).',
    if (this == ImageKind.playIcon &&
        image.bytes > PlayLimits.iconKilobytes.value * 1024)
      'Make it ${PlayLimits.iconKilobytes.value} KB or smaller.',
  ];
}
