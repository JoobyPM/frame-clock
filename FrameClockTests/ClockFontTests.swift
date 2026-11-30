import CoreText
import Testing
import UIKit

@testable import FrameClock

struct ClockFontTests {
  private static let font = UIFont.clockDigits(ofSize: 100)

  @Test
  func givesEveryDigitTheSameWidth() {
    let widths = Set("0123456789".map { width(of: String($0)) })

    #expect(widths.count == 1)
  }

  @Test
  func centresTheColonOnTheDigits() {
    let digits = ink(of: "0123456789")
    let colon = ink(of: ":")

    #expect(abs(colon.midY - digits.midY) < 1)
  }

  @Test
  func isAsHighAsTheLineAskedFor() {
    #expect(abs(UIFont.clockDigits(lineHeight: 40).lineHeight - 40) < 0.01)
  }

  private func width(of text: String) -> CGFloat {
    (text as NSString).size(withAttributes: [.font: Self.font]).width
  }

  /// The rectangle the characters paint, relative to the baseline.
  private func ink(of text: String) -> CGRect {
    CTLineGetBoundsWithOptions(
      CTLineCreateWithAttributedString(
        NSAttributedString(string: text, attributes: [.font: Self.font])),
      .useGlyphPathBounds)
  }
}
