import CoreText
import UIKit

extension UIFont {
  private static let referenceSize: CGFloat = 100

  /// The face of everything the clock writes. Fixed-width digits keep every reading the same
  /// width, so the text never shifts between frames; the proportional system face avoids the
  /// slashed zero of monospaced fonts.
  static func clockDigits(ofSize size: CGFloat) -> UIFont {
    let font = UIFont.monospacedDigitSystemFont(ofSize: size, weight: .medium)
    // The system font has a second colon that stands at the middle height of the digits, where
    // the usual one stands on the baseline like a colon in a sentence. The system picks it by
    // itself for a colon between digits, but the clock draws each character on its own.
    let centredColon: [UIFontDescriptor.FeatureKey: Int] = [
      .type: kStylisticAlternativesType, .selector: kStylisticAltThreeOnSelector,
    ]
    // Setting the features replaces the ones the font has, which make the digits fixed-width.
    let features =
      font.fontDescriptor.object(forKey: .featureSettings)
      as? [[UIFontDescriptor.FeatureKey: Int]] ?? []
    return UIFont(
      descriptor: font.fontDescriptor.addingAttributes([
        .featureSettings: features + [centredColon]
      ]), size: size)
  }

  /// The clock face at the size at which one line of text is as high as given.
  static func clockDigits(lineHeight: CGFloat) -> UIFont {
    clockDigits(ofSize: referenceSize * lineHeight / clockDigits(ofSize: referenceSize).lineHeight)
  }
}
