import 'package:characters/characters.dart';

import '../../../core/colours.dart';
import 'image_facts.dart';
import 'logo.dart';
import 'screenshots.dart';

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
    this.id = '',
    required this.name,
    required this.packageId,
    required this.stores,
    this.ready = const {},
    this.shortDescription = '',
    this.subtitle = '',
    this.keywords = '',
    this.done = const {},
    this.logo = const Logo(),
    this.images = const {},
    this.screenshots = const ScreenshotSet(),
  });

  /// Throws if [json] is not a saved project.
  factory Project.fromJson(
    Map<String, dynamic> json, {
    String id = '',
  }) => Project(
    id: id,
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
    // Projects saved by an earlier version have none of these.
    shortDescription: json['shortDescription'] as String? ?? '',
    subtitle: json['subtitle'] as String? ?? '',
    keywords: json['keywords'] as String? ?? '',
    done: {
      for (final id in json['done'] as List<dynamic>? ?? const []) id as String,
    },
    logo: json['logo'] == null
        ? const Logo()
        : Logo.fromJson(json['logo'] as Map<String, dynamic>),
    images: {
      for (final MapEntry(:key, :value)
          in (json['images'] as Map<String, dynamic>? ?? const {}).entries)
        ImageKind.values.byName(key): ImageFacts.fromJson(
          value as Map<String, dynamic>,
        ),
    },
    screenshots: json['screenshots'] == null
        ? const ScreenshotSet()
        : ScreenshotSet.fromJson(json['screenshots'] as Map<String, dynamic>),
  );

  /// Where the browser keeps the project, so it is not in the saved data.
  /// Empty for the project of a version that had only one.
  final String id;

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

  final Logo logo;

  /// The last file checked for each kind of image.
  final Map<ImageKind, ImageFacts> images;

  final ScreenshotSet screenshots;

  /// The key of the uploaded logo.
  String get symbolKey => id.isEmpty ? 'symbol' : 'symbol-$id';

  /// The keys of all pictures that the browser stores for this project.
  Set<String> get pictureKeys => {
    if (logo.hasSymbol) symbolKey,
    for (final shot in screenshots.shots) ...shot.captures.values,
  };

  /// Everything that changes how the exported icons look.
  String get iconDesign => [
    logo.background.name,
    logo.size,
    logo.hasSymbol ? 'symbol' : initialsOf(name),
    // Only if chosen, so that exports of an earlier version still count.
    if (logo.ownBackground case final colour?) 'on ${hexOf(colour)}',
    if (logo.ownInitials case final colour? when !logo.hasSymbol)
      'in ${hexOf(colour)}',
  ].join(' ');

  /// False again as soon as the design changes.
  bool get iconsExported => logo.exportedAs == iconDesign;

  Project copyWith({
    String? name,
    String? packageId,
    Set<Store>? stores,
    Set<Ready>? ready,
    String? shortDescription,
    String? subtitle,
    String? keywords,
    Set<String>? done,
    Logo? logo,
    Map<ImageKind, ImageFacts>? images,
    ScreenshotSet? screenshots,
  }) => Project(
    id: id,
    name: name ?? this.name,
    packageId: packageId ?? this.packageId,
    stores: stores ?? this.stores,
    ready: ready ?? this.ready,
    shortDescription: shortDescription ?? this.shortDescription,
    subtitle: subtitle ?? this.subtitle,
    keywords: keywords ?? this.keywords,
    done: done ?? this.done,
    logo: logo ?? this.logo,
    images: images ?? this.images,
    screenshots: screenshots ?? this.screenshots,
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
    'logo': logo.toJson(),
    'images': {
      for (final MapEntry(:key, :value) in images.entries)
        key.name: value.toJson(),
    },
    'screenshots': screenshots.toJson(),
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
