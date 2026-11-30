import Testing
import UIKit

@testable import FrameClock

@MainActor
struct ReadingViewTests {
  @Test(arguments: ["012.3", "456.7", "890.1", "111.1", "777.7"])
  func drawsDigitsThatOCRReadsBackInOrder(text: String) throws {
    let view = readingView()

    view.text = text

    let recognized = try Snapshot(of: view).recognizedDigits()
    #expect(recognized == text.filter(\.isNumber))
  }

  @Test
  func drawsTheDecimalPointBetweenSecondsAndTenths() throws {
    let view = readingView()

    view.text = "012.3"

    let recognized = try Snapshot(of: view).recognizedText()
    #expect(recognized == ["012.3"])
  }

  @Test(arguments: [
    (1100.0, 750.0),
    (750.0, 1100.0),
    (1100.0, 180.0),
  ])
  func scalesTheDigitsToFillItsBounds(width: Double, height: Double) {
    let view = readingView(width: width, height: height)

    view.text = "000.0"

    let digits = view.subviews.map(\.frame).reduce(CGRect.null) { $0.union($1) }
    #expect(view.bounds.contains(digits))
    #expect(max(digits.width / width, digits.height / height) >= 0.85)
  }

  @Test
  func reusesTheSameGlyphImageWhenACharacterRecurs() {
    let view = readingView()
    view.text = "111.1"
    view.layoutIfNeeded()
    let first = view.subviews.map { $0.layer.contents as AnyObject }

    view.text = "222.2"
    view.layoutIfNeeded()
    view.text = "111.1"
    view.layoutIfNeeded()

    let again = view.subviews.map { $0.layer.contents as AnyObject }
    #expect(first.count == 5)
    #expect(zip(first, again).allSatisfy { $0 === $1 })
  }

  private func readingView(width: Double = 1100, height: Double = 750) -> ReadingView {
    let view = ReadingView(frame: CGRect(x: 0, y: 0, width: width, height: height))
    view.layoutIfNeeded()
    return view
  }
}
