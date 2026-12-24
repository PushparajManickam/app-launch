import '../../core/utils/validators.dart';
import '../../shared/models/app_project.dart';
import '../../shared/models/release_task.dart';
import '../../shared/models/store_listing.dart';

bool _idValid(AppProject p) => Validators.bundleId(p.bundleId) == null;
bool _listingValid(AppProject p) =>
    p.listing.problemsFor(AppPlatform.ios).isEmpty;
bool _hasIcon(AppProject p) => p.icon != null;
bool _hasPrivacy(AppProject p) =>
    p.listing.problem(ListingField.privacyUrl) == null;

String _bundleId(AppProject p) => p.bundleId;

String _usage(AppProject p) =>
    '<!-- Info.plist -->\n'
    '<key>NSCameraUsageDescription</key>\n'
    '<string>${p.name} uses the camera to add photos to your notes.</string>\n'
    '<key>NSPhotoLibraryUsageDescription</key>\n'
    '<string>${p.name} opens your photos so you can attach one.</string>';

String _privacyManifest(AppProject p) => '''
<!-- PrivacyInfo.xcprivacy: an empty starting point, fill in what applies -->
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>NSPrivacyTracking</key>
    <false/>
    <key>NSPrivacyTrackingDomains</key>
    <array/>
    <key>NSPrivacyCollectedDataTypes</key>
    <array/>
    <key>NSPrivacyAccessedAPITypes</key>
    <array/>
</dict>
</plist>''';

String _open(AppProject p) => switch (p.framework) {
  Framework.flutter => 'open ios/Runner.xcworkspace',
  Framework.reactNative =>
    'cd ios && pod install && cd ..\nopen ios/*.xcworkspace',
  Framework.native => 'xed .',
};

String _version(AppProject p) => p.framework == Framework.flutter
    ? '# pubspec.yaml\nversion: ${p.version}+${p.buildNumber}'
    : '# Xcode, target, General, Identity\n'
          'Version: ${p.version}\nBuild: ${p.buildNumber}';

String _tryRelease(AppProject p) => switch (p.framework) {
  Framework.flutter => 'flutter run --release',
  Framework.reactNative => 'npx react-native run-ios --mode Release',
  Framework.native =>
    '# Xcode: Product, Scheme, Edit Scheme, Run\nBuild Configuration: Release',
};

String _archive(AppProject p) => p.framework == Framework.flutter
    ? 'flutter build ipa --release\n# build/ios/ipa/*.ipa'
    : '# Xcode: choose "Any iOS Device", then\nProduct > Archive';

const iosPhases = [
  ReleasePhase('Prepare', [
    ReleaseTask(
      'i.account',
      'Join the Apple Developer Program',
      'Membership is paid yearly. Organisations also need a D-U-N-S number, '
          'which can take a while to arrive.',
      link: 'https://developer.apple.com/programs/enroll/',
      linkLabel: 'Open enrolment',
    ),
    ReleaseTask(
      'i.xcode',
      'Install Xcode 26 or later on a Mac',
      'Apple has required the iOS 26 SDK for uploads since 28 April 2026. No '
          'Mac? A cloud Mac build service works too.',
      link: 'https://developer.apple.com/news/upcoming-requirements/',
      linkLabel: 'Read Apple’s requirements',
    ),
    ReleaseTask(
      'i.id',
      'Set a valid bundle ID',
      'The App Store uses this ID to recognise your app. It cannot change '
          'after your first upload.',
      auto: _idValid,
      section: 'edit',
      sectionLabel: 'Edit app details',
    ),
    ReleaseTask(
      'i.register',
      'Register the bundle ID with Apple',
      'Turn on only the capabilities your app uses, such as push '
          'notifications.',
      code: _bundleId,
      link: 'https://developer.apple.com/account/resources/identifiers/list',
      linkLabel: 'Open identifiers',
    ),
    ReleaseTask(
      'i.minimum',
      'Support iOS 13 or later as the minimum',
      'App Store Connect rejects uploads with a lower deployment target.',
    ),
    ReleaseTask(
      'i.usage',
      'Explain each permission',
      'Say what the user gets. Missing text crashes the app, and vague text '
          'is a common reason for rejection. Replace these examples.',
      code: _usage,
    ),
    ReleaseTask(
      'i.manifest',
      'Add a privacy manifest',
      'List the data you collect and any restricted system APIs you call.',
      code: _privacyManifest,
    ),
  ]),
  ReleasePhase('Sign', [
    ReleaseTask(
      'i.open',
      'Open the project in Xcode',
      'Open the workspace, not the .xcodeproj, when your app uses packages.',
      code: _open,
    ),
    ReleaseTask(
      'i.signing',
      'Turn on automatic signing',
      'In Signing & Capabilities, tick “Automatically manage signing” and '
          'choose your team. Xcode creates the certificate and profile.',
    ),
  ]),
  ReleasePhase('Build', [
    ReleaseTask(
      'i.version',
      'Set the version and build number',
      'Raise the build number for every upload of the same version.',
      code: _version,
    ),
    ReleaseTask(
      'i.try',
      'Test the release version on an iPhone',
      'The simulator hides speed, camera and permission problems.',
      code: _tryRelease,
    ),
    ReleaseTask(
      'i.archive',
      'Build the archive',
      'This creates the file you send to Apple.',
      code: _archive,
    ),
  ]),
  ReleasePhase('App Store', publishing: true, [
    ReleaseTask(
      'i.create',
      'Create the app in App Store Connect',
      'Add a new app and choose the bundle ID you registered.',
      link: 'https://appstoreconnect.apple.com/apps',
      linkLabel: 'Open App Store Connect',
    ),
    ReleaseTask(
      'i.upload',
      'Upload the build',
      'Use Transporter, or Distribute App in Xcode’s Organizer. Processing '
          'takes a few minutes.',
      link: 'https://apps.apple.com/app/transporter/id1450874784',
      linkLabel: 'Get Transporter',
    ),
    ReleaseTask(
      'i.testflight',
      'Try the build in TestFlight',
      'Install the exact build you will submit on at least one real device.',
    ),
    ReleaseTask(
      'i.listing',
      'Write the store text',
      'Name, description, keywords and a support URL, within the limits.',
      auto: _listingValid,
      section: 'listing',
      sectionLabel: 'Edit store text',
    ),
    ReleaseTask(
      'i.icon',
      'Make the app icon',
      'The studio exports the 1024 × 1024 icon without transparency.',
      auto: _hasIcon,
      section: 'icon',
      sectionLabel: 'Open icon studio',
    ),
    ReleaseTask(
      'i.screenshots',
      'Upload screenshots',
      'Add 1 to 10 for iPhone 6.9" or 6.5". Apps that run on iPad also need '
          '13" screenshots.',
      section: 'screenshots',
      sectionLabel: 'Open screenshot studio',
    ),
    ReleaseTask(
      'i.privacy',
      'Add a privacy policy',
      'Every app on the App Store needs a public privacy policy page.',
      auto: _hasPrivacy,
      section: 'listing',
      sectionLabel: 'Add the URL',
    ),
    ReleaseTask(
      'i.appprivacy',
      'Answer the App Privacy questions',
      'Your answers become the privacy label on your store page.',
    ),
    ReleaseTask(
      'i.age',
      'Answer the age rating questions',
      'Apple replaced its age rating questionnaire. The new answers have been '
          'required since 31 January 2026.',
    ),
    ReleaseTask(
      'i.review',
      'Give the reviewer what they need',
      'If your app has a login, provide a demo account in App Store Connect. '
          'Do not store that password here.',
    ),
    ReleaseTask(
      'i.phased',
      'Choose a phased release for updates',
      'Apple can deliver an update gradually over seven days, and you can '
          'pause it.',
      optional: true,
    ),
  ]),
];
