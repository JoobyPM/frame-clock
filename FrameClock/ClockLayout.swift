import CoreGraphics

/// Where the parts of the clock go inside the area that the band and the safe area leave free.
/// A part that the settings leave out has no frame.
struct ClockLayout: Equatable {
  /// Leaves a margin around the digits so OCR never sees them touch the band.
  private static let marginFraction: CGFloat = 0.05

  /// The gap between the date and what is under it, as a fraction of the short side.
  private static let gapFraction: CGFloat = 0.05

  /// The least share of the height the QR code gets when it stands under the digits, so that
  /// its modules do not become too fine to film. The value is a judgement, not a measured limit.
  private static let minimumQRCodeShare: CGFloat = 0.3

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

  /// The QR code together with the clear space around it.
  let qrCode: CGRect?

  /// - Parameters:
  ///   - readingAspectRatio: The width of the digits divided by their height.
  ///   - qrCodeClearSpace: The space a QR code needs to be clear on every side, as a fraction
  ///     of its own side.
  init(
    content: CGRect, settings: ClockSettings, readingAspectRatio: CGFloat,
    qrCodeClearSpace: CGFloat
  ) {
    let shortSide = min(content.width, content.height)
    let gap = shortSide * Self.gapFraction
    let margin = CGSize(
      width: content.width * Self.marginFraction, height: content.height * Self.marginFraction)
    // Everything that is drawn stays within `free`. Only the clear space of the QR code, which
    // is margin enough by itself, may reach beyond it: sideways and down to the edge of the
    // content, and up to the date or the edge.
    var free = content.insetBy(dx: margin.width, dy: margin.height)
    var roomAbove = margin.height
    let roomBelow = margin.height
    let roomBeside = margin.width

    if settings.showsDate {
      let height = shortSide * Self.dateHeightFraction(of: settings.dateSize)
      date = Self.wholePoints(x: free.minX, y: free.minY, width: free.width, height: height)
      free = free.divided(atDistance: height + gap, from: .minYEdge).remainder
      roomAbove = gap
    } else {
      date = nil
    }

    let fullReadingHeight = min(free.width / readingAspectRatio, free.height)
    let clear = qrCodeClearSpace
    // The widest code that is centred in `free` and has its clear space on both sides.
    let widestCode = min(free.width, (free.width + 2 * roomBeside) / (1 + 2 * clear))

    /// The frame of a code with its clear space, given the frame of the code itself.
    func withClearSpace(x: CGFloat, y: CGFloat, side: CGFloat) -> CGRect {
      Self.wholePoints(
        x: x - clear * side, y: y - clear * side, width: side * (1 + 2 * clear),
        height: side * (1 + 2 * clear))
    }

    switch (settings.face, settings.qrCodePosition) {
    case (.digits, _):
      reading = Self.wholePoints(
        x: free.midX - fullReadingHeight * readingAspectRatio / 2,
        y: free.midY - fullReadingHeight / 2,
        width: fullReadingHeight * readingAspectRatio, height: fullReadingHeight)
      qrCode = nil

    case (.qrCode, _):
      let side = min(
        widestCode, free.height,
        (free.height + 2 * min(roomAbove, roomBelow)) / (1 + 2 * clear))
      reading = nil
      qrCode = withClearSpace(x: free.midX - side / 2, y: free.midY - side / 2, side: side)

    case (.digitsAndQRCode, .below):
      // From the top: the digits, the clear space of the code, the code. The three are centred
      // in `free`, and the clear space under the code has to end at the edge of the content.
      // The digits keep their full size and the code takes the room that is left. Only where
      // that is too little for a code that can be scanned do the digits give way.
      let roomForCode = min(
        (free.height - fullReadingHeight) / (1 + clear),
        (free.height - fullReadingHeight + 2 * roomBelow) / (1 + 3 * clear))
      let side = min(widestCode, max(roomForCode, free.height * Self.minimumQRCodeShare))
      let readingHeight = min(
        fullReadingHeight, free.height - side * (1 + clear),
        free.height + 2 * roomBelow - side * (1 + 3 * clear))
      let top = free.midY - (readingHeight + clear * side + side) / 2
      reading = Self.wholePoints(
        x: free.midX - readingHeight * readingAspectRatio / 2, y: top,
        width: readingHeight * readingAspectRatio, height: readingHeight)
      qrCode = withClearSpace(
        x: free.midX - side / 2, y: top + readingHeight + clear * side, side: side)

    case (.digitsAndQRCode, .right):
      // From the left: the digits, the clear space of the code, the code, which is as high as
      // the digits. The three are centred in `free`, as large as the height and the width
      // allow with the clear space of the code inside the content.
      let height = min(
        free.height, (free.height + 2 * min(roomAbove, roomBelow)) / (1 + 2 * clear),
        free.width / (readingAspectRatio + 1 + clear),
        (free.width + 2 * roomBeside) / (readingAspectRatio + 1 + 3 * clear))
      let readingWidth = height * readingAspectRatio
      let left = free.midX - (readingWidth + clear * height + height) / 2
      let top = free.midY - height / 2
      reading = Self.wholePoints(x: left, y: top, width: readingWidth, height: height)
      qrCode = withClearSpace(x: left + readingWidth + clear * height, y: top, side: height)
    }
  }

  /// On whole points, so that whatever is drawn in the frame starts on a pixel boundary and
  /// stays sharp.
  private static func wholePoints(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat)
    -> CGRect
  {
    CGRect(x: x.rounded(), y: y.rounded(), width: width.rounded(), height: height.rounded())
  }
}
