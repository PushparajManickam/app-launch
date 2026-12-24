import '../../core/constants/store_specs.dart';
import '../../core/utils/validators.dart';
import '../../shared/models/app_project.dart';
import '../../shared/models/release_task.dart';
import '../../shared/models/store_listing.dart';

bool _idValid(AppProject p) => Validators.androidId(p.androidId) == null;
bool _listingValid(AppProject p) =>
    p.listing.problemsFor(AppPlatform.android).isEmpty;
bool _hasIcon(AppProject p) => p.icon != null;
bool _hasPrivacy(AppProject p) =>
    p.listing.problem(ListingField.privacyUrl) == null;

String _versionCode(AppProject p) => switch (p.framework) {
  Framework.flutter => '# pubspec.yaml\nversion: ${p.version}+${p.buildNumber}',
  _ =>
    '// android/app/build.gradle.kts\n'
        'defaultConfig {\n'
        '    applicationId = "${p.androidId}"\n'
        '    versionCode = ${p.buildNumber}\n'
        '    versionName = "${p.version}"\n'
        '}',
};

String _targetApi(AppProject p) =>
    '// app/build.gradle.kts\n'
    'android {\n'
    '    compileSdk = ${StoreLimits.playTargetApi}\n'
    '    defaultConfig {\n'
    '        targetSdk = ${StoreLimits.playTargetApi}\n'
    '    }\n'
    '}';

String _keystore(AppProject p) =>
    'keytool -genkeypair -v -keystore ${slug(p.name)}-upload.jks '
    '-storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias upload';

String _keyProperties(AppProject p) =>
    '# android/key.properties\n'
    'storePassword=<your store password>\n'
    'keyPassword=<your key password>\n'
    'keyAlias=upload\n'
    'storeFile=<full path to ${slug(p.name)}-upload.jks>';

String _gitignore(AppProject p) => 'key.properties\n*.jks\n*.keystore';

String _signing(AppProject p) => '''
// app/build.gradle.kts
import java.util.Properties

val keyProps = Properties().apply {
    val file = rootProject.file("key.properties")
    if (file.exists()) file.inputStream().use { load(it) }
}

android {
    signingConfigs {
        create("release") {
            keyAlias = keyProps.getProperty("keyAlias")
            keyPassword = keyProps.getProperty("keyPassword")
            storeFile = keyProps.getProperty("storeFile")?.let { file(it) }
            storePassword = keyProps.getProperty("storePassword")
        }
    }
    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
        }
    }
}''';

String _tryRelease(AppProject p) => switch (p.framework) {
  Framework.flutter => 'flutter run --release',
  Framework.reactNative => 'npx react-native run-android --mode release',
  Framework.native => './gradlew installRelease',
};

String _bundle(AppProject p) => switch (p.framework) {
  Framework.flutter =>
    'flutter build appbundle --release\n'
        '# build/app/outputs/bundle/release/app-release.aab',
  Framework.reactNative =>
    'cd android\n./gradlew bundleRelease\n'
        '# app/build/outputs/bundle/release/app-release.aab',
  Framework.native =>
    './gradlew bundleRelease\n'
        '# app/build/outputs/bundle/release/app-release.aab',
};

const androidPhases = [
  ReleasePhase('Prepare', [
    ReleaseTask(
      'a.account',
      'Create a Google Play developer account',
      'You pay a one-time registration fee and verify your identity. '
          'Verification can take days, so start here.',
      link: 'https://play.google.com/console/signup',
      linkLabel: 'Open Play Console sign-up',
    ),
    ReleaseTask(
      'a.id',
      'Set a valid application ID',
      'Google Play uses this ID to recognise your app. It can never change '
          'after your first upload.',
      auto: _idValid,
      section: 'edit',
      sectionLabel: 'Edit app details',
    ),
    ReleaseTask(
      'a.target',
      'Target Android 16 (API ${StoreLimits.playTargetApi})',
      'Google Play has required this for new apps and updates since '
          '31 August 2026.',
      code: _targetApi,
      link: 'https://support.google.com/googleplay/android-developer/answer/11926878',
      linkLabel: 'Read the target API rules',
    ),
    ReleaseTask(
      'a.version',
      'Set the version in your code',
      'Raise the build number for every upload. Google Play rejects a number '
          'it has already seen.',
      code: _versionCode,
    ),
    ReleaseTask(
      'a.permissions',
      'Remove permissions you do not use',
      'Open the merged AndroidManifest.xml. Packages can add permissions you '
          'never asked for, and you must explain each sensitive one.',
    ),
  ]),
  ReleasePhase('Sign', [
    ReleaseTask(
      'a.keystore',
      'Create an upload key',
      'This file proves that updates come from you. Run the command once and '
          'choose strong passwords.',
      code: _keystore,
    ),
    ReleaseTask(
      'a.backup',
      'Back up the key and its passwords',
      'Store the .jks file and passwords in a password manager. AppLaunch '
          'never asks for them.',
    ),
    ReleaseTask(
      'a.keyprops',
      'Create key.properties',
      'Gradle reads your passwords from this file, so they stay out of your '
          'source code.',
      code: _keyProperties,
    ),
    ReleaseTask(
      'a.gitignore',
      'Keep signing files out of Git',
      'Add these lines to android/.gitignore before your next commit.',
      code: _gitignore,
    ),
    ReleaseTask(
      'a.signing',
      'Connect the key to your release build',
      'Merge this into your existing app/build.gradle.kts.',
      code: _signing,
    ),
  ]),
  ReleasePhase('Build', [
    ReleaseTask(
      'a.try',
      'Test the release version on a phone',
      'Release builds remove unused code and can behave differently from '
          'debug builds.',
      code: _tryRelease,
    ),
    ReleaseTask(
      'a.bundle',
      'Build the app bundle',
      'Google Play needs an .aab file for new apps, not an .apk.',
      code: _bundle,
    ),
  ]),
  ReleasePhase('Google Play', publishing: true, [
    ReleaseTask(
      'a.create',
      'Create the app in Play Console',
      'Choose the default language, app or game, and free or paid. A free '
          'app cannot become paid later.',
      link: 'https://play.google.com/console',
      linkLabel: 'Open Play Console',
    ),
    ReleaseTask(
      'a.listing',
      'Write the store text',
      'Name, short description and full description, within the limits.',
      auto: _listingValid,
      section: 'listing',
      sectionLabel: 'Edit store text',
    ),
    ReleaseTask(
      'a.icon',
      'Make the app icon',
      'The studio exports the 512 × 512 store icon and every launcher size.',
      auto: _hasIcon,
      section: 'icon',
      sectionLabel: 'Open icon studio',
    ),
    ReleaseTask(
      'a.graphics',
      'Upload screenshots and a feature graphic',
      'You need 2 to 8 phone screenshots and one 1024 × 500 feature graphic.',
      section: 'screenshots',
      sectionLabel: 'Open screenshot studio',
    ),
    ReleaseTask(
      'a.privacy',
      'Add a privacy policy',
      'Host it on a public page. Google Play links to it from your listing.',
      auto: _hasPrivacy,
      section: 'listing',
      sectionLabel: 'Add the URL',
    ),
    ReleaseTask(
      'a.datasafety',
      'Complete the Data safety form',
      'Declare what you and your packages collect. Check the documentation '
          'of each analytics, ads and sign-in package.',
    ),
    ReleaseTask(
      'a.rating',
      'Complete the content rating and audience forms',
      'Both are under App content in Play Console.',
    ),
    ReleaseTask(
      'a.closed',
      'Run the closed test, if your account needs it',
      'Personal accounts created after 13 November 2023 need 12 testers opted '
          'in for 14 days in a row before production access. Tick this if '
          'your account is exempt.',
      link: 'https://support.google.com/googleplay/android-developer/answer/14151465',
      linkLabel: 'Read the testing rules',
    ),
    ReleaseTask(
      'a.rollout',
      'Release to production in stages',
      'Start with a small percentage of users and watch crashes before you '
          'raise it. A first release always goes to everyone.',
      optional: true,
    ),
  ]),
];
