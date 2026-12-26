import '../../../core/store_limits.dart';
import '../../project/domain/project.dart';
import '../../project/domain/screenshots.dart';

/// Longer texts no longer read well at the size of a store listing.
const maxCaption = 45;
const maxTitle = 30;

extension ScreenshotRules on ScreenshotSize {
  Store get store =>
      this == ScreenshotSize.playPhone ? Store.googlePlay : Store.appStore;

  String get label => switch (this) {
    ScreenshotSize.playPhone => 'Google Play phone',
    ScreenshotSize.iphone => 'iPhone 6.9 inch',
    ScreenshotSize.ipad => 'iPad 13 inch',
  };

  PixelSize get pixels => switch (this) {
    ScreenshotSize.playPhone => PlayLimits.phoneScreenshot.value,
    ScreenshotSize.iphone => AppStoreLimits.iphoneScreenshot.value,
    ScreenshotSize.ipad => AppStoreLimits.ipadScreenshot.value,
  };

  String get sizeText => '${pixels.width} × ${pixels.height} px';

  double get aspectRatio => pixels.width / pixels.height;

  int get least => switch (store) {
    Store.googlePlay => PlayLimits.minPhoneScreenshots.value,
    Store.appStore => AppStoreLimits.minScreenshots.value,
  };

  int get most => switch (store) {
    Store.googlePlay => PlayLimits.maxPhoneScreenshots.value,
    Store.appStore => AppStoreLimits.maxScreenshots.value,
  };

  String get advice => switch (this) {
    ScreenshotSize.playPhone =>
      'Google Play shows $least to $most of these. Take your captures on an '
          'Android phone or emulator.',
    ScreenshotSize.iphone =>
      'The App Store shows $least to $most of these, and scales them down for '
          'smaller iPhones. Take your captures on an iPhone or in the '
          'Simulator: Apple can reject pictures that show Android.',
    ScreenshotSize.ipad =>
      'Apple needs $least to $most of these if your app runs on iPad. Take '
          'your captures on an iPad or in the Simulator.',
  };

  /// Apple asks for iPad pictures only if the app runs there.
  bool neededBy(ScreenshotSet set) =>
      this != ScreenshotSize.ipad || !set.iphoneOnly;
}
