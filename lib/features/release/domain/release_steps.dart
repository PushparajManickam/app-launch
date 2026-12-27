import 'dart:convert';

import '../../project/domain/project.dart';

/// Text to copy and where it goes.
typedef CopyBlock = ({String where, String code});

class ReleaseStep {
  const ReleaseStep({
    required this.id,
    required this.title,
    required this.why,
    required this.blocks,
    required this.warning,
  });

  /// Saved with the project, so never rename one.
  final String id;
  final String title;
  final String why;
  final List<CopyBlock> blocks;
  final String warning;
}

List<ReleaseStep> releaseSteps(Store store, Project project) => switch (store) {
  Store.googlePlay => _android,
  Store.appStore => _ios(project),
};

/// The commands and Gradle code follow
/// https://docs.flutter.dev/deployment/android
const _android = [
  ReleaseStep(
    id: 'android.version',
    title: 'Set the version',
    why:
        'The name is what people see. The number after the plus must go up '
        'with every upload.',
    blocks: [(where: 'pubspec.yaml', code: 'version: 1.0.0+1')],
    warning: 'Google Play refuses a build number it has already seen.',
  ),
  ReleaseStep(
    id: 'android.key',
    title: 'Create an upload key',
    why: 'This key proves that updates come from you.',
    blocks: [
      (
        where: 'Terminal',
        // One line, because Windows and macOS break lines differently.
        code:
            'keytool -genkey -v -keystore upload-keystore.jks -storetype JKS '
            '-keyalg RSA -keysize 2048 -validity 10000 -alias upload',
      ),
    ],
    warning:
        'Back up the file and its password somewhere other than this laptop.',
  ),
  ReleaseStep(
    id: 'android.gradle',
    title: 'Connect the key to Gradle',
    why:
        'Gradle reads the key details from a file that stays on your machine. '
        'On Windows, write the path with double backslashes.',
    blocks: [
      (
        where: 'android/key.properties',
        code:
            'storePassword=[YOUR PASSWORD]\n'
            'keyPassword=[YOUR PASSWORD]\n'
            'keyAlias=upload\n'
            'storeFile=[PATH TO KEYSTORE]',
      ),
      (
        where: 'android/app/build.gradle.kts, merge into the file',
        code: '''
import java.util.Properties
import java.io.FileInputStream

// Above the android block
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {
    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties.getProperty("keyAlias")
            keyPassword = keystoreProperties.getProperty("keyPassword")
            storeFile = keystoreProperties.getProperty("storeFile")?.let { file(it) }
            storePassword = keystoreProperties.getProperty("storePassword")
        }
    }
    buildTypes {
        release {
            // Replaces the line that uses "debug"
            signingConfig = signingConfigs.getByName("release")
        }
    }
}''',
      ),
    ],
    warning:
        'Add key.properties and the keystore to .gitignore before you commit.',
  ),
  ReleaseStep(
    id: 'android.bundle',
    title: 'Build the app bundle',
    why:
        'Google Play takes one bundle and makes a smaller download for each '
        'phone.',
    blocks: [(where: 'Terminal', code: 'flutter build appbundle --release')],
    warning:
        'Upload the .aab file. New apps on Google Play cannot use an .apk.',
  ),
  ReleaseStep(
    id: 'android.tryout',
    title: 'Try the release build',
    why:
        'Release mode can behave differently from debug, so open it on a real '
        'phone.',
    blocks: [(where: 'Terminal', code: 'flutter run --release')],
    warning:
        'Check sign-in, notifications and anything that uses native plugins.',
  ),
  ReleaseStep(
    id: 'android.testing',
    title: 'Upload to a testing track',
    why: 'Testers get the app through Google Play, just as users will.',
    blocks: [
      (
        where: 'Upload this file',
        code: 'build/app/outputs/bundle/release/app-release.aab',
      ),
    ],
    // https://support.google.com/googleplay/android-developer/answer/14151465
    warning:
        'Personal accounts created after 13 November 2023 must first run a '
        'closed test with at least 12 testers for 14 days in a row.',
  ),
  ReleaseStep(
    id: 'android.fingerprint',
    title: 'Register the Play signing key',
    why:
        'Google signs the app again before phones get it. Google Sign-In, '
        'Maps and app links can fail until they know that key. If your app '
        'uses none of these, mark this as done.',
    // https://support.google.com/googleplay/android-developer/answer/9842756
    blocks: [
      (
        where: 'Play Console, copy each SHA-1 and SHA-256 you see here',
        code:
            'Protected with Play > Play Store distribution > '
            'Go to Play app signing > App signing key',
      ),
      (
        where: 'Firebase, if you use it. Paste each one here',
        code: 'Project settings > Your apps > Add fingerprint',
      ),
    ],
    warning:
        'The upload key has its own fingerprints. Copy the ones for the app '
        'signing key, because that is the key on the app people download.',
  ),
];

/// The commands follow https://docs.flutter.dev/deployment/ios
List<ReleaseStep> _ios(Project project) => [
  const ReleaseStep(
    id: 'ios.version',
    title: 'Set the version',
    why: 'Flutter passes these numbers to Xcode for you.',
    blocks: [(where: 'pubspec.yaml', code: 'version: 1.0.0+1')],
    warning: 'Each upload of the same version needs a higher build number.',
  ),
  ReleaseStep(
    id: 'ios.bundleId',
    title: 'Register the bundle ID',
    why: 'Apple needs to know the ID before it accepts a build.',
    blocks: [(where: 'Apple Developer, Identifiers', code: project.packageId)],
    warning: appStoreAllows(project.packageId)
        ? 'The bundle ID cannot change after your first upload.'
        : 'Apple does not allow underscores. Choose an ID without them for '
              'iOS, and use it in Xcode too.',
  ),
  ReleaseStep(
    id: 'ios.record',
    title: 'Create the app record',
    why:
        'This is the page in App Store Connect where builds and listing text '
        'live.',
    blocks: [
      (
        where: 'App Store Connect, new app',
        code:
            'Name: ${project.name}\n'
            'Bundle ID: ${project.packageId}\n'
            'SKU: ${project.packageId.split('.').last}',
      ),
    ],
    warning:
        'App names are unique across the store, so have a second choice ready.',
  ),
  ReleaseStep(
    id: 'ios.permissions',
    title: 'Explain each permission',
    why:
        'iOS shows this text when the app asks for access. This example is '
        'for saving photos. If your app asks for nothing, mark this as done.',
    blocks: [
      (
        where: 'ios/Runner/Info.plist',
        code:
            '<key>NSPhotoLibraryAddUsageDescription</key>\n'
            '<string>Save pictures from '
            '${const HtmlEscape(HtmlEscapeMode.element).convert(project.name)} '
            'to your photos.</string>',
      ),
    ],
    warning: 'A missing explanation crashes the app the moment it asks.',
  ),
  const ReleaseStep(
    id: 'ios.signing',
    title: 'Set up signing',
    why:
        'Open the workspace, choose your team, and turn on automatic signing. '
        'Xcode then creates the distribution certificate.',
    blocks: [
      (where: 'Terminal, on your Mac', code: 'open ios/Runner.xcworkspace'),
    ],
    warning: 'Open the .xcworkspace file, not the .xcodeproj next to it.',
  ),
  const ReleaseStep(
    id: 'ios.archive',
    title: 'Build the archive',
    why: 'This makes a signed file that is ready for App Store Connect.',
    blocks: [
      (where: 'Terminal, on your Mac', code: 'flutter build ipa --release'),
    ],
    warning:
        'If signing fails here, go back one step and check the selected team.',
  ),
  const ReleaseStep(
    id: 'ios.testflight',
    title: 'Send it to TestFlight',
    why:
        'Upload the file with the Transporter app, then add yourself as a '
        'tester.',
    blocks: [
      (where: 'Drag this into Transporter', code: 'build/ios/ipa/*.ipa'),
    ],
    warning:
        'Apple processes the build first, so it will not appear straight away.',
  ),
];
