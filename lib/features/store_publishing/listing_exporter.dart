import 'dart:convert';

import '../../shared/models/app_project.dart';
import '../../shared/models/store_listing.dart';

/// Store text in the folder layout fastlane supply and deliver read.
Map<String, List<int>> buildListingFiles(AppProject project) {
  String text(ListingField f) => project.listing[f].trim();
  final files = <String, String>{
    if (project.targets(AppPlatform.android)) ...{
      'fastlane/metadata/android/en-US/title.txt': text(ListingField.title),
      'fastlane/metadata/android/en-US/short_description.txt': text(
        ListingField.shortDescription,
      ),
      'fastlane/metadata/android/en-US/full_description.txt': text(
        ListingField.description,
      ),
    },
    if (project.targets(AppPlatform.ios)) ...{
      'fastlane/metadata/en-US/name.txt': text(ListingField.title),
      'fastlane/metadata/en-US/subtitle.txt': text(ListingField.subtitle),
      'fastlane/metadata/en-US/promotional_text.txt': text(ListingField.promo),
      'fastlane/metadata/en-US/description.txt': text(ListingField.description),
      'fastlane/metadata/en-US/keywords.txt': text(ListingField.keywords),
      'fastlane/metadata/en-US/privacy_url.txt': text(ListingField.privacyUrl),
      'fastlane/metadata/en-US/support_url.txt': text(ListingField.supportUrl),
    },
  };
  return {
    for (final e in files.entries)
      if (e.value.isNotEmpty) e.key: utf8.encode(e.value),
  };
}
