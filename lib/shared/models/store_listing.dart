import 'dart:convert';

import '../../core/constants/store_specs.dart';
import '../../core/utils/validators.dart';
import 'app_project.dart';

enum ListingField {
  title('App name', StoreLimits.playTitle),
  shortDescription('Short description', StoreLimits.playShortDescription),
  subtitle('Subtitle', StoreLimits.appStoreSubtitle),
  promo('Promotional text', StoreLimits.appStorePromo),
  description('Full description', StoreLimits.description),
  keywords('Keywords', StoreLimits.appStoreKeywordBytes),
  privacyUrl('Privacy policy URL', null),
  supportUrl('Support URL', null);

  const ListingField(this.label, this.limit);
  final String label;
  final int? limit;
}

/// Store text, keyed by field so forms, counters and exports share one list.
class StoreListing {
  const StoreListing([this._values = const {}]);

  factory StoreListing.fromJson(Map<String, dynamic> json) => StoreListing({
    for (final f in ListingField.values)
      if (json[f.name] case final String v) f: v,
  });

  final Map<ListingField, String> _values;

  String operator [](ListingField field) => _values[field] ?? '';

  StoreListing set(ListingField field, String value) =>
      StoreListing({..._values, field: value});

  Map<String, dynamic> toJson() => {
    for (final e in _values.entries) e.key.name: e.value,
  };

  /// Length in the unit the store counts.
  int lengthOf(ListingField field) => field == ListingField.keywords
      ? utf8.encode(this[field].trim()).length
      : this[field].trim().length;

  /// What stops this field from being accepted, or null when it is fine.
  String? problem(ListingField field) {
    if (this[field].trim().isEmpty) return '${field.label} is empty.';
    final limit = field.limit;
    if (limit != null && lengthOf(field) > limit) {
      return '${field.label} is ${lengthOf(field) - limit} over the limit.';
    }
    if (limit == null && !Validators.isHttpsUrl(this[field])) {
      return '${field.label} must start with https://';
    }
    return null;
  }

  static List<ListingField> requiredFor(AppPlatform platform) =>
      switch (platform) {
        AppPlatform.android => const [
          ListingField.title,
          ListingField.shortDescription,
          ListingField.description,
        ],
        AppPlatform.ios => const [
          ListingField.title,
          ListingField.description,
          ListingField.keywords,
          ListingField.supportUrl,
        ],
      };

  /// Problems in required fields, plus optional fields that are filled wrongly.
  List<String> problemsFor(AppPlatform platform) {
    final required = requiredFor(platform);
    final optional = platform == AppPlatform.ios
        ? const [ListingField.subtitle, ListingField.promo]
        : const <ListingField>[];
    return [
      for (final f in required) ?problem(f),
      for (final f in optional)
        if (this[f].isNotEmpty) ?problem(f),
    ];
  }
}
