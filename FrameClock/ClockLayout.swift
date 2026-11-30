import CoreGraphics

/// Where the parts of the clock go inside the area that the band and the safe area leave free.
/// A part that the settings leave out has no frame.
struct ClockLayout: Equatable {
  /// Leaves a black margin around the digits so OCR never sees them touch the band.
  private static let marginFraction: CGFloat = 0.05

  /// The gap between two parts, as a fraction of the short side.
  private static let gapFraction: CGFloat = 0.05

  /// The least share of the height the QR code gets when it stands under the digits, so that
  /// its modules do not become too fine to film. The value is a judgement, not a measured limit.
  private static let minimumQRCodeShare: CGFloat = 0.4

  /// The height of the line with the date, as a fraction of the short side.
  private static func dateHeightFraction(of size: ClockSettings.DateSize) -> CGFloat {
    switch size {
    case .small: 0.07
    case .medium: 0.1
    case .large: 0.14
    }
  }

  let date: CGRect?
  let reading: CGRect?
  let qrCode: CGRect?

  init(content: CGRect, settings: ClockSettings, readingAspectRatio: CGFloat) {
    let shortSide = min(content.width, content.height)
    let gap = shortSide * Self.gapFraction
    var free = content.insetBy(
      dx: content.width * Self.marginFraction, dy: content.height * Self.marginFraction)

    if settings.showsDate {
      let height = shortSide * Self.dateHeightFraction(of: settings.dateSize)
      date = Self.wholePoints(x: free.minX, y: free.minY, width: free.width, height: height)
      free = free.divided(atDistance: height + gap, from: .minYEdge).remainder
    } else {
      date = nil
    }
    let fullReadingHeight = min(free.width / readingAspectRatio, free.height)

    switch (settings.face, settings.qrCodePosition) {
    case (.digits, _):
      reading = Self.wholePoints(
        x: free.midX - fullReadingHeight * readingAspectRatio / 2,
        y: free.midY - fullReadingHeight / 2,
        width: fullReadingHeight * readingAspectRatio, height: fullReadingHeight)
      qrCode = nil
    case (.qrCode, _):
      let side = min(free.width, free.height)
      reading = nil
      qrCode = Self.wholePoints(
        x: free.midX - side / 2, y: free.midY - side / 2, width: side, height: side)
    case (.digitsAndQRCode, .below):
      // The digits keep their full size and the code takes the room that is left under them.
      // Only where that is too little for a code that can be scanned do the digits give way.
      let side = min(
        free.width,
        max(free.height - gap - fullReadingHeight, free.height * Self.minimumQRCodeShare))
      let readingHeight = min(fullReadingHeight, free.height - gap - side)
      let top = free.midY - (readingHeight + gap + side) / 2
      reading = Self.wholePoints(
        x: free.midX - readingHeight * readingAspectRatio / 2, y: top,
        width: readingHeight * readingAspectRatio, height: readingHeight)
      qrCode = Self.wholePoints(
        x: free.midX - side / 2, y: top + readingHeight + gap, width: side, height: side)
    case (.digitsAndQRCode, .right):
      // Side by side the two are equally high, and as large as the pair can be.
      let height = min(free.height, (free.width - gap) / (readingAspectRatio + 1))
      let readingWidth = height * readingAspectRatio
      let left = free.midX - (readingWidth + gap + height) / 2
      let top = free.midY - height / 2
      reading = Self.wholePoints(x: left, y: top, width: readingWidth, height: height)
      qrCode = Self.wholePoints(
        x: left + readingWidth + gap, y: top, width: height, height: height)
    }
  }

  /// On whole points, so that whatever is drawn in the frame starts on a pixel boundary and
  /// stays sharp.
  private static func wholePoints(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat)
    -> CGRect
  {
    CGRect(
      x: x.rounded(), y: y.rounded(), width: width.rounded(.down), height: height.rounded(.down))
  }
}
