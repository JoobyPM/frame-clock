import CoreGraphics

/// Where the parts of the clock go inside the area that the band and the safe area leave free.
struct ClockLayout: Equatable {
  /// Leaves a black margin around the digits so OCR never sees them touch the band.
  private static let marginFraction: CGFloat = 0.05

  let reading: CGRect

  init(content: CGRect, readingAspectRatio: CGFloat) {
    let free = content.insetBy(
      dx: content.width * Self.marginFraction, dy: content.height * Self.marginFraction)
    let scale = min(free.width / readingAspectRatio, free.height)
    reading = Self.wholePoints(
      Self.centred(CGSize(width: scale * readingAspectRatio, height: scale), in: free))
  }

  private static func centred(_ size: CGSize, in rect: CGRect) -> CGRect {
    CGRect(
      x: rect.midX - size.width / 2, y: rect.midY - size.height / 2,
      width: size.width, height: size.height)
  }

  /// Whatever is drawn in a frame on whole points starts on a pixel boundary and stays sharp.
  private static func wholePoints(_ rect: CGRect) -> CGRect {
    CGRect(
      x: rect.minX.rounded(), y: rect.minY.rounded(),
      width: rect.width.rounded(.down), height: rect.height.rounded(.down))
  }
}
