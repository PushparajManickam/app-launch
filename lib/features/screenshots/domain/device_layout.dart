import 'dart:math' as math;

import '../../../core/store_limits.dart';

/// The empty edge around the text and the device, as a share of the width.
const pageMargin = 0.08;

/// The device's frame. Its short side is always [deviceShortSide] units.
const deviceShortSide = 160;
const deviceBezel = 5;

/// Where the device goes, in pixels of the exported file. [unit] is the size
/// of one device unit.
typedef DeviceBox = ({
  double left,
  double top,
  double width,
  double height,
  double unit,
});

/// Fits a device with [capture] on its screen between [top] and the bottom.
///
/// The device is as wide as the margins allow and may run off the bottom edge,
/// but at least 80% of its screen stays in the picture.
DeviceBox placeDevice(
  PixelSize page,
  PixelSize capture, {
  required double top,
}) {
  // No device is longer than this. Longer captures get cropped.
  const longest = 2.4;
  const screenShort = deviceShortSide - 2 * deviceBezel;
  final short = math.min(capture.width, capture.height);
  double side(int pixels) =>
      screenShort * math.min<double>(pixels / short, longest) + 2 * deviceBezel;
  final width = side(capture.width), height = side(capture.height);

  final room = page.height - top;
  final unit = math.min(
    page.width * (1 - 2 * pageMargin) / width,
    room / (deviceBezel + 0.8 * (height - 2 * deviceBezel)),
  );
  // A wide device can be shorter than the room, and then sits in the middle.
  final spare = math.max(0, room - height * unit);
  return (
    left: (page.width - width * unit) / 2,
    top: top + spare / 2,
    width: width * unit,
    height: height * unit,
    unit: unit,
  );
}
