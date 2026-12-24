import '../constants/store_specs.dart';

/// Form validators return null when valid, otherwise what to fix.
abstract final class Validators {
  static final _androidSegment = RegExp(r'^[a-zA-Z][a-zA-Z0-9_]*$');
  static final _bundleSegment = RegExp(r'^[a-zA-Z0-9-]+$');
  static final _version = RegExp(r'^\d+\.\d+\.\d+$');

  static String? appName(String? value) {
    final name = (value ?? '').trim();
    if (name.length < 2) return 'Enter a name with at least 2 characters.';
    if (name.length > StoreLimits.playTitle) {
      return 'Both stores allow ${StoreLimits.playTitle} characters at most.';
    }
    return null;
  }

  static String? androidId(String? value) => _identifier(
    value,
    _androidSegment,
    'Start each part with a letter, then use letters, numbers or _.',
  );

  static String? bundleId(String? value) => _identifier(
    value,
    _bundleSegment,
    'Use letters, numbers and hyphens, separated by dots.',
  );

  static String? _identifier(String? value, RegExp segment, String rule) {
    final id = (value ?? '').trim();
    final parts = id.split('.');
    if (parts.length < 2) return 'Use at least two parts, like com.acme.notes.';
    if (!parts.every(segment.hasMatch)) return rule;
    if (id.startsWith('com.example')) {
      return 'The stores reject com.example. Use your own domain or name.';
    }
    return null;
  }

  static String? version(String? value) =>
      _version.hasMatch((value ?? '').trim())
      ? null
      : 'Use three numbers, like 1.0.0.';

  static String? buildNumber(String? value) {
    final n = int.tryParse((value ?? '').trim());
    if (n == null || n < 1) return 'Enter a whole number from 1 upwards.';
    if (n > StoreLimits.maxVersionCode) {
      return 'Google Play allows ${StoreLimits.maxVersionCode} at most.';
    }
    return null;
  }

  static bool isHttpsUrl(String value) {
    final uri = Uri.tryParse(value.trim());
    return uri != null && uri.scheme == 'https' && uri.host.contains('.');
  }

  static String? optionalUrl(String? value) {
    final url = (value ?? '').trim();
    if (url.isEmpty || isHttpsUrl(url)) return null;
    return 'Enter a full address that starts with https://';
  }
}

/// Lowercase letters and digits only, never starting with a digit, so the
/// result is legal in both an application ID and a bundle ID.
String slug(String text, {String fallback = 'app'}) {
  final s = text
      .toLowerCase()
      .replaceAll(RegExp('[^a-z0-9]'), '')
      .replaceFirst(RegExp(r'^\d+'), '');
  return s.isEmpty ? fallback : s;
}

String suggestAppId(String publisher, String appName) =>
    'com.${slug(publisher, fallback: 'mycompany')}.${slug(appName)}';
