import 'package:characters/characters.dart';

enum Store {
  googlePlay('Google Play', 'Google Play'),
  appStore('App Store', 'the App Store');

  const Store(this.label, this.inSentence);

  final String label;
  final String inSentence;
}

/// What the user said was finished during setup.
enum Ready {
  code('Finished app code'),
  icon('App icon'),
  screenshots('Screenshots'),
  listingText('Listing text'),
  privacyPolicy('Privacy policy page');

  const Ready(this.label);

  final String label;
}

class Project {
  const Project({
    required this.name,
    required this.packageId,
    required this.stores,
    this.ready = const {},
    this.shortDescription = '',
    this.subtitle = '',
    this.keywords = '',
    this.done = const {},
  });

  /// Throws if [json] is not a saved project.
  factory Project.fromJson(Map<String, dynamic> json) => Project(
    name: json['name'] as String,
    packageId: json['packageId'] as String,
    stores: {
      for (final name in json['stores'] as List<dynamic>)
        Store.values.byName(name as String),
    },
    ready: {
      for (final name in json['ready'] as List<dynamic>)
        Ready.values.byName(name as String),
    },
    // Projects saved before the checklist existed have none of these.
    shortDescription: json['shortDescription'] as String? ?? '',
    subtitle: json['subtitle'] as String? ?? '',
    keywords: json['keywords'] as String? ?? '',
    done: {
      for (final id in json['done'] as List<dynamic>? ?? const []) id as String,
    },
  );

  final String name;
  final String packageId;
  final Set<Store> stores;
  final Set<Ready> ready;

  /// Google Play listing text.
  final String shortDescription;

  /// App Store listing text.
  final String subtitle;
  final String keywords;

  /// Ids of the ticked release steps and checklist items.
  final Set<String> done;

  Project copyWith({
    String? name,
    String? packageId,
    Set<Store>? stores,
    Set<Ready>? ready,
    String? shortDescription,
    String? subtitle,
    String? keywords,
    Set<String>? done,
  }) => Project(
    name: name ?? this.name,
    packageId: packageId ?? this.packageId,
    stores: stores ?? this.stores,
    ready: ready ?? this.ready,
    shortDescription: shortDescription ?? this.shortDescription,
    subtitle: subtitle ?? this.subtitle,
    keywords: keywords ?? this.keywords,
    done: done ?? this.done,
  );

  Project toggled(String id) =>
      copyWith(done: done.contains(id) ? done.difference({id}) : {...done, id});

  Map<String, dynamic> toJson() => {
    'name': name,
    'packageId': packageId,
    'stores': [for (final store in stores) store.name],
    'ready': [for (final item in ready) item.name],
    'shortDescription': shortDescription,
    'subtitle': subtitle,
    'keywords': keywords,
    'done': [...done],
  };
}

final _packageId = RegExp(r'^[a-z][a-z0-9_]*(\.[a-z][a-z0-9_]*)+$');

/// Android's rules for an application ID, kept to lowercase.
/// https://developer.android.com/build/configure-app-module
bool isValidPackageId(String id) => _packageId.hasMatch(id);

/// Apple allows only letters, digits, hyphens and periods.
/// https://developer.apple.com/documentation/bundleresources/information-property-list/cfbundleidentifier
bool appStoreAllows(String id) => !id.contains('_');

/// Up to two capitals for the stand-in icon.
String initialsOf(String name) {
  final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
  if (words.isEmpty) return 'A';
  return words.take(2).map((w) => w.characters.first.toUpperCase()).join();
}
