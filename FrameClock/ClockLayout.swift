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

  /// The height of the date, as a fraction of the short side.
  private static let dateHeightFraction: CGFloat = 0.1

  let date: CGRect?
  let reading: CGRect?
  let qrCode: CGRect?

  init(content: CGRect, settings: ClockSettings, readingAspectRatio: CGFloat) {
    let shortSide = min(content.width, content.height)
    let gap = shortSide * Self.gapFraction
    var free = content.insetBy(
      dx: content.width * Self.marginFraction, dy: content.height * Self.marginFraction)

    if settings.showsDate {
      let height = shortSide * Self.dateHeightFraction
      date = Self.frame(width: free.width, height: height, centredAcross: free, top: free.minY)
      free = free.divided(atDistance: height + gap, from: .minYEdge).remainder
    } else {
      date = nil
    }
    let fullReadingHeight = min(free.width / readingAspectRatio, free.height)

    switch settings.face {
    case .digits:
      reading = Self.frame(
        width: fullReadingHeight * readingAspectRatio, height: fullReadingHeight,
        centredAcross: free, top: free.midY - fullReadingHeight / 2)
      qrCode = nil
    case .qrCode:
      let side = min(free.width, free.height)
      reading = nil
      qrCode = Self.frame(
        width: side, height: side, centredAcross: free, top: free.midY - side / 2)
    case .digitsAndQRCode:
      // The digits keep their full size and the code takes the room that is left under them.
      // Only where that is too little for a code that can be scanned do the digits give way.
      let side = min(
        free.width,
        max(free.height - gap - fullReadingHeight, free.height * Self.minimumQRCodeShare))
      let readingHeight = min(fullReadingHeight, free.height - gap - side)
      let top = free.midY - (readingHeight + gap + side) / 2
      reading = Self.frame(
        width: readingHeight * readingAspectRatio, height: readingHeight,
        centredAcross: free, top: top)
      qrCode = Self.frame(
        width: side, height: side, centredAcross: free, top: top + readingHeight + gap)
    }
  }

  /// On whole points, so that whatever is drawn in the frame starts on a pixel boundary and
  /// stays sharp.
  private static func frame(
    width: CGFloat, height: CGFloat, centredAcross rect: CGRect, top: CGFloat
  ) -> CGRect {
    CGRect(
      x: (rect.midX - width / 2).rounded(), y: top.rounded(),
      width: width.rounded(.down), height: height.rounded(.down))
  }
}
