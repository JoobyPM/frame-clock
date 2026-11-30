import Testing
import UIKit

@testable import FrameClock

@MainActor
struct ReadingViewTests {
  @Test(arguments: ["012.3", "456.7", "890.1"])
  func drawsDigitsThatOCRReadsBackInOrder(text: String) throws {
    let screen = screen(showing: text)

    let recognized = try Snapshot(of: screen).recognizedDigits()
    #expect(recognized == text.filter(\.isNumber))
  }

  @Test
  func drawsTheDecimalPointBetweenSecondsAndTenths() throws {
    let screen = screen(showing: "012.3")

    let recognized = try Snapshot(of: screen).recognizedText()
    #expect(recognized == ["012.3"])
  }

  @Test(arguments: [
    (1100.0, 750.0),
    (750.0, 1100.0),
    (1100.0, 180.0),
    (150.0, 40.0),
  ])
  func scalesTheDigitsToFillItsBounds(width: Double, height: Double) {
    let view = readingView(width: width, height: height)

    view.text = "000.0"

    let digits = view.subviews.map(\.frame).reduce(CGRect.null) { $0.union($1) }
    #expect(view.bounds.contains(digits))
    #expect(max(digits.width / width, digits.height / height) >= 0.95)
  }

  @Test
  func drawsTheDigitsFromTheTopEdgeToTheBottomEdgeOfAViewOfItsOwnShape() throws {
    let view = readingView(width: (200 * ReadingView.aspectRatio).rounded(.up), height: 200)

    view.text = "000.0"

    let snapshot = try Snapshot(of: view)
    let paintedRows = (0..<200).filter { row in
      (0..<Int(view.bounds.width)).contains { !snapshot.pixel(x: $0, y: row).isUnpainted }
    }
    #expect(try #require(paintedRows.first) <= 2)
    #expect(try #require(paintedRows.last) >= 197)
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

  /// The reading as the clock lays it out, on black with a margin around it, which is how OCR
  /// gets to see it.
  private func screen(showing text: String) -> UIView {
    let screen = UIView(frame: CGRect(x: 0, y: 0, width: 1100, height: 750))
    screen.backgroundColor = .black
    let view = ReadingView(
      frame: ClockLayout(
        content: screen.bounds, settings: ClockSettings(),
        readingAspectRatio: ReadingView.aspectRatio
      ).reading ?? .zero)
    screen.addSubview(view)
    view.layoutIfNeeded()
    view.text = text
    return screen
  }

  private func readingView(width: Double = 1100, height: Double = 750) -> ReadingView {
    let view = ReadingView(frame: CGRect(x: 0, y: 0, width: width, height: height))
    view.layoutIfNeeded()
    return view
  }
}
