const minSymbolSize = 60;
const maxSymbolSize = 180;
const symbolSizeStep = 5;

/// The largest symbol size, in percent, that no launcher crops.
///
/// [reach] is how far the symbol's outermost pixel is from the centre of its
/// box, as a share of the box width. The safe zone is a circle as wide as the
/// box at 100%, so a reach of 0.5 just fits.
int largestSafeSize(double reach) =>
    (0.5 / reach * 100 / symbolSizeStep).floor() * symbolSizeStep;
