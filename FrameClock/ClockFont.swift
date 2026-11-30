import UIKit

extension UIFont {
  private static let referenceSize: CGFloat = 100

  /// The face of everything the clock writes. Fixed-width digits keep every reading the same
  /// width, so the text never shifts between frames; the proportional system face avoids the
  /// slashed zero of monospaced fonts.
  static func clockDigits(ofSize size: CGFloat) -> UIFont {
    .monospacedDigitSystemFont(ofSize: size, weight: .medium)
  }

  /// The clock face at the size at which one line of text is as high as given.
  static func clockDigits(lineHeight: CGFloat) -> UIFont {
    clockDigits(ofSize: referenceSize * lineHeight / clockDigits(ofSize: referenceSize).lineHeight)
  }
}
