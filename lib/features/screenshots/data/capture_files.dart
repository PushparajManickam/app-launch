import '../../../core/browser/browser.dart';
import '../../project/domain/screenshots.dart';
import '../../validator/data/image_inspector.dart';
import '../domain/screenshot_rules.dart';

/// Stores the images among [files], but no more than there is [room] for.
/// Returns their keys, and what to tell the user about the others.
Future<({List<String> keys, String? problem})> storeCaptures(
  Browser browser,
  List<PickedFile> files, {
  required ScreenshotSize size,
  required int room,
}) async {
  final images = <PickedFile>[], unreadable = <String>[];
  for (final file in files) {
    if (await inspectImage(file.bytes) == null) {
      unreadable.add(file.name);
    } else {
      images.add(file);
    }
  }
  final left = images.length - room;
  final problems = [
    if (unreadable.isNotEmpty)
      '${unreadable.join(', ')} could not be read. Choose PNG or JPEG images.',
    if (left > 0)
      '${size.store.label} takes ${size.most} screenshots at most, '
          'so $left ${left == 1 ? 'file was' : 'files were'} left out.',
  ];

  final keys = <String>[];
  // A key is never used twice, so a preview cannot show an older picture.
  final now = DateTime.now().microsecondsSinceEpoch;
  try {
    for (final image in images.take(room)) {
      final key = 'capture-$now-${keys.length}';
      await browser.writeImage(key, image.bytes);
      keys.add(key);
    }
  } on Object {
    problems.add(
      keys.isEmpty
          ? 'The captures could not be saved. Allow this site to store data '
                'in your browser, then try again.'
          : 'Only ${keys.length} of ${images.length} captures could be saved. '
                'Your browser may be out of storage space.',
    );
  }
  return (keys: keys, problem: problems.isEmpty ? null : problems.join(' '));
}
