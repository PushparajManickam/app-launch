/// One store rule and the official page that states it.
class StoreLimit<T> {
  const StoreLimit(this.value, this.source);

  final T value;
  final String source;
}

typedef PixelSize = ({int width, int height});

const _playAssets =
    'https://support.google.com/googleplay/android-developer/answer/9866151';
const _playSetup =
    'https://support.google.com/googleplay/android-developer/answer/9859152';
const _appleInfo =
    'https://developer.apple.com/help/app-store-connect/reference/app-information/app-information/';
const _appleScreenshots =
    'https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/';

/// Every store limit in the app. Checked on 24 December 2026.
abstract final class PlayLimits {
  static const icon = StoreLimit<PixelSize>((
    width: 512,
    height: 512,
  ), _playAssets);
  static const iconKilobytes = StoreLimit(1024, _playAssets);
  static const featureGraphic = StoreLimit<PixelSize>((
    width: 1024,
    height: 500,
  ), _playAssets);
  static const minPhoneScreenshots = StoreLimit(2, _playAssets);
  static const maxPhoneScreenshots = StoreLimit(8, _playAssets);

  /// Any 9:16 size from 320 to 3840 px works. Google asks for at least
  /// 1080 px before it recommends an app.
  static const phoneScreenshot = StoreLimit<PixelSize>((
    width: 1080,
    height: 1920,
  ), _playAssets);
  static const appName = StoreLimit(30, _playSetup);
  static const shortDescription = StoreLimit(80, _playSetup);
}

abstract final class AppStoreLimits {
  /// Apple asks for a full-bleed, opaque background.
  static const icon = StoreLimit<PixelSize>((
    width: 1024,
    height: 1024,
  ), 'https://developer.apple.com/design/human-interface-guidelines/app-icons');
  static const minScreenshots = StoreLimit(1, _appleScreenshots);
  static const maxScreenshots = StoreLimit(10, _appleScreenshots);

  /// Apple scales this one down for every smaller iPhone.
  static const iphoneScreenshot = StoreLimit<PixelSize>((
    width: 1320,
    height: 2868,
  ), _appleScreenshots);

  /// Required if the app runs on iPad.
  static const ipadScreenshot = StoreLimit<PixelSize>((
    width: 2064,
    height: 2752,
  ), _appleScreenshots);
  static const appName = StoreLimit(30, _appleInfo);
  static const subtitle = StoreLimit(30, _appleInfo);

  /// Counted in bytes, so most accented letters and emoji use several.
  static const keywordBytes = StoreLimit(
    100,
    'https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information/',
  );
}

/// Android's adaptive icon, in the units its guide uses (dp).
abstract final class AdaptiveIcon {
  static const _guide =
      'https://developer.android.com/develop/ui/views/launch/icon_design_adaptive';

  /// The whole layer.
  static const layer = StoreLimit(108.0, _guide);

  /// The most a launcher shows.
  static const visible = StoreLimit(72.0, _guide);

  /// The circle that no launcher crops.
  static const safeZone = StoreLimit(66.0, _guide);

  /// [layer] at the largest screen density, 4 pixels per dp.
  static const pixels = 432;
}
