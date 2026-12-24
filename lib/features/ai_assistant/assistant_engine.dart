import '../../core/services/readiness.dart';
import '../../shared/models/app_project.dart';

typedef Topic = ({Set<String> words, String answer});

const suggestedQuestions = [
  'What should I do next?',
  'What is the difference between an APK and an AAB?',
  'I lost my upload key. What now?',
  'Why do apps get rejected?',
  'Do I need a Mac?',
];

const _topics = <Topic>[
  (
    words: {'apk', 'aab', 'bundle', 'difference'},
    answer:
        'An APK is a file a phone can install directly. An AAB (app '
        'bundle) is what you upload to Google Play, which then builds a '
        'smaller APK for each device. New apps on Google Play must use an AAB.',
  ),
  (
    words: {'lost', 'lose', 'forgot', 'key', 'keystore', 'password', 'reset'},
    answer:
        'If you use Play App Signing, which new apps do, you can recover. '
        'In Play Console open your app’s signing page and request an upload '
        'key reset. Create a new key, upload its certificate and wait for '
        'Google to confirm. Back up the new key this time.',
  ),
  (
    words: {'reject', 'rejected', 'rejection', 'review', 'declined'},
    answer:
        'Common reasons are crashes, placeholder content, a login without '
        'a demo account, vague permission text, a missing privacy policy and '
        'data forms that do not match what the app does. Read the message, '
        'fix that point, then reply or submit again.',
  ),
  (
    words: {'mac', 'windows', 'linux', 'xcode'},
    answer:
        'Android builds work on Windows, Mac and Linux. iOS builds need '
        'macOS with Xcode. Without a Mac you can use a cloud build service '
        'that runs macOS for you, and still manage the listing from any '
        'browser.',
  ),
  (
    words: {'tester', 'testers', 'closed', 'testing', '12', '14', 'personal'},
    answer:
        'Personal Google Play accounts created after 13 November 2023 '
        'need a closed test with at least 12 testers who stay opted in for 14 '
        'days in a row. After that you can apply for production access.',
  ),
  (
    words: {'version', 'build', 'number', 'code', 'versioncode'},
    answer:
        'The version, like 1.2.0, is what users see. The build number is '
        'for the stores and must go up with every upload, even when the '
        'version stays the same.',
  ),
  (
    words: {'privacy', 'policy', 'data', 'safety', 'gdpr'},
    answer:
        'Publish a privacy policy on a public web page and add its URL '
        'under Store publishing. Then complete Data safety on Google Play and '
        'App Privacy on the App Store. Include what your packages collect, '
        'not only your own code.',
  ),
  (
    words: {'screenshot', 'screenshots', 'size', 'sizes', 'feature', 'graphic'},
    answer:
        'Google Play needs 2 to 8 phone screenshots and a 1024 × 500 '
        'feature graphic. The App Store needs 1 to 10 for iPhone 6.9" or '
        '6.5", plus iPad 13" if your app runs on iPad. The Screenshot studio '
        'exports each size.',
  ),
  (
    words: {'icon', 'logo', 'adaptive', 'transparent'},
    answer:
        'Google Play uses a 512 × 512 PNG, and the App Store uses '
        '1024 × 1024 without transparency. Keep the important part in the '
        'middle, because Android can crop icons to a circle. The Icon studio '
        'exports every size.',
  ),
  (
    words: {'sign', 'signing', 'certificate', 'provisioning', 'profile'},
    answer:
        'Signing proves an update comes from you. On Android you create '
        'one upload key and keep it safe. On iOS, turn on automatic signing '
        'in Xcode and it manages certificates and profiles.',
  ),
  (
    words: {'long', 'days', 'time', 'wait', 'how'},
    answer:
        'Review times vary and neither store guarantees one. Many reviews '
        'finish within a few days, and first submissions can take longer. '
        'Allow extra time for account verification and closed testing.',
  ),
];

final _nextWords = {'next', 'left', 'blocking', 'remaining', 'ready', 'start'};

/// Keyword lookup over built-in answers. No AI model is involved.
String answerQuestion(String question, AppProject project) {
  final words = question
      .toLowerCase()
      .split(RegExp('[^a-z0-9]+'))
      .where((w) => w.isNotEmpty)
      .toSet();
  if (words.intersection(_nextWords).isNotEmpty) return _next(project);

  Topic? best;
  var bestScore = 0;
  for (final topic in _topics) {
    final score = words.intersection(topic.words).length;
    if (score > bestScore) {
      best = topic;
      bestScore = score;
    }
  }
  return best?.answer ??
      'I do not have an answer for that. Try asking about signing, version '
          'numbers, screenshots, privacy forms, testing or rejections.';
}

String _next(AppProject project) => [
  for (final platform in AppPlatform.values)
    if (project.targets(platform))
      switch (Readiness(project, platform)) {
        Readiness(isReady: true) =>
          '${platform.store}: every task is done. Submit when you are '
              'happy with the build.',
        final r =>
          '${platform.store}: ${r.headline}. Next: '
              '${r.remaining.take(3).map((t) => t.title).join('; ')}.',
      },
].join('\n\n');
