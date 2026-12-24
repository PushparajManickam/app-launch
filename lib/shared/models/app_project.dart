import 'icon_design.dart';
import 'store_listing.dart';

enum AppPlatform {
  android('Android', 'Google Play'),
  ios('iOS', 'App Store');

  const AppPlatform(this.label, this.store);
  final String label;
  final String store;
}

enum Framework {
  flutter('Flutter'),
  reactNative('React Native'),
  native('Kotlin / Swift');

  const Framework(this.label);
  final String label;
}

/// One app the user is preparing for release. Immutable; edit with [copyWith].
class AppProject {
  const AppProject({
    required this.id,
    required this.name,
    required this.framework,
    required this.platforms,
    this.androidId = '',
    this.bundleId = '',
    this.version = '1.0.0',
    this.buildNumber = 1,
    this.listing = const StoreListing(),
    this.icon,
    this.doneTasks = const {},
  });

  factory AppProject.fromJson(Map<String, dynamic> json) => AppProject(
    id: json['id'] as String,
    name: json['name'] as String,
    framework: Framework.values.byName(json['framework'] as String),
    platforms: {
      for (final p in json['platforms'] as List)
        AppPlatform.values.byName(p as String),
    },
    androidId: json['androidId'] as String? ?? '',
    bundleId: json['bundleId'] as String? ?? '',
    version: json['version'] as String? ?? '1.0.0',
    buildNumber: json['buildNumber'] as int? ?? 1,
    listing: StoreListing.fromJson(
      json['listing'] as Map<String, dynamic>? ?? const {},
    ),
    icon: json['icon'] == null
        ? null
        : IconDesign.fromJson(json['icon'] as Map<String, dynamic>),
    doneTasks: {...(json['doneTasks'] as List? ?? const []).cast<String>()},
  );

  final String id;
  final String name;
  final Framework framework;
  final Set<AppPlatform> platforms;
  final String androidId;
  final String bundleId;
  final String version;
  final int buildNumber;
  final StoreListing listing;

  /// Null until the user has made an icon.
  final IconDesign? icon;

  /// IDs of tasks ticked by hand. Automatic tasks are derived, never stored.
  final Set<String> doneTasks;

  bool targets(AppPlatform platform) => platforms.contains(platform);

  AppProject copyWith({
    String? name,
    Framework? framework,
    Set<AppPlatform>? platforms,
    String? androidId,
    String? bundleId,
    String? version,
    int? buildNumber,
    StoreListing? listing,
    IconDesign? icon,
    Set<String>? doneTasks,
  }) => AppProject(
    id: id,
    name: name ?? this.name,
    framework: framework ?? this.framework,
    platforms: platforms ?? this.platforms,
    androidId: androidId ?? this.androidId,
    bundleId: bundleId ?? this.bundleId,
    version: version ?? this.version,
    buildNumber: buildNumber ?? this.buildNumber,
    listing: listing ?? this.listing,
    icon: icon ?? this.icon,
    doneTasks: doneTasks ?? this.doneTasks,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'framework': framework.name,
    'platforms': [for (final p in platforms) p.name],
    'androidId': androidId,
    'bundleId': bundleId,
    'version': version,
    'buildNumber': buildNumber,
    'listing': listing.toJson(),
    'icon': icon?.toJson(),
    'doneTasks': doneTasks.toList(),
  };
}
