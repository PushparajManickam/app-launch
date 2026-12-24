/// Published store limits. Checked against Google Play Console Help and
/// App Store Connect Help on 24 December 2026; see docs/STORE_RULES.md.
library;

abstract final class StoreLimits {
  static const playTitle = 30;
  static const playShortDescription = 80;
  static const description = 4000;
  static const appStoreName = 30;
  static const appStoreSubtitle = 30;
  static const appStorePromo = 170;

  /// Apple counts keywords in UTF-8 bytes, not characters.
  static const appStoreKeywordBytes = 100;
  static const playTargetApi = 36;
  static const maxVersionCode = 2100000000;
}

/// An output size the screenshot studio can export.
class StoreSize {
  const StoreSize(this.id, this.label, this.width, this.height);
  final String id;
  final String label;
  final int width;
  final int height;

  bool get isLandscape => width > height;
  String get dimensions => '$width × $height';
}

const storeSizes = [
  StoreSize('play-phone', 'Google Play phone', 1080, 1920),
  StoreSize('play-tablet', 'Google Play tablet', 1440, 2560),
  StoreSize('play-feature', 'Google Play feature graphic', 1024, 500),
  StoreSize('iphone-6-9', 'iPhone 6.9"', 1320, 2868),
  StoreSize('iphone-6-5', 'iPhone 6.5"', 1284, 2778),
  StoreSize('ipad-13', 'iPad 13"', 2064, 2752),
];
