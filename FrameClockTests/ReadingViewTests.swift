import Testing
import UIKit

@testable import FrameClock

@MainActor
struct ReadingViewTests {
  @Test(arguments: ["012.3", "456.7", "890.1"], [UIUserInterfaceStyle.dark, .light])
  func drawsDigitsThatOCRReadsBackInOrder(text: String, style: UIUserInterfaceStyle) throws {
    let screen = screen(showing: text, style: style)

    let recognized = try Snapshot(of: screen).recognizedDigits()
    #expect(recognized == text.filter(\.isNumber))
  }

  @Test(arguments: [UIUserInterfaceStyle.dark, .light])
  func drawsWhiteDigitsInTheDarkAppearanceAndBlackOnesInTheLight(style: UIUserInterfaceStyle)
    throws
  {
    let snapshot = try Snapshot(of: screen(showing: "012.3", style: style))

    #expect(snapshot.hasPixel { $0.isWhite })
    #expect(snapshot.hasPixel { $0.isBlack })
    // The corner of the screen is background.
    #expect(
      style == .dark ? snapshot.pixel(x: 2, y: 2).isBlack : snapshot.pixel(x: 2, y: 2).isWhite)
  }

  @Test
  func redrawsTheDigitsWhenTheAppearanceChanges() throws {
    let view = readingView()
    view.overrideUserInterfaceStyle = .dark
    view.updateTraitsIfNeeded()
    view.text = "888.8"
    view.layoutIfNeeded()
    #expect(try Snapshot(of: view).hasPixel { $0.isWhite })

    view.overrideUserInterfaceStyle = .light
    view.updateTraitsIfNeeded()
    view.layoutIfNeeded()

    let snapshot = try Snapshot(of: view)
    #expect(snapshot.hasPixel { $0.isBlack })
    #expect(!snapshot.hasPixel { $0.isWhite })
  }

  @Test
  func drawsTheDecimalPointBetweenSecondsAndTenths() throws {
    let screen = screen(showing: "012.3")

    let recognized = try Snapshot(of: screen).recognizedText()
    #expect(recognized == ["012.3"])
  }

  @Test(arguments: ["21:26:07.3", "49:07", "07.3", "15:49:07"])
  func drawsEveryFormatSoThatOCRReadsItsDigits(text: String) throws {
    let screen = screen(showing: text, style: .dark)

    let recognized = try Snapshot(of: screen).recognizedDigits()
    #expect(recognized == text.filter(\.isNumber))
  }

  @Test(
    arguments: [
      CGSize(width: 1100, height: 750),
      CGSize(width: 750, height: 1100),
      CGSize(width: 1100, height: 180),
      CGSize(width: 150, height: 40),
    ], ClockReading.Format.allCases)
  func scalesTheDigitsToFillItsBounds(size: CGSize, format: ClockReading.Format) {
    let sample = ClockReading.sample(of: format)
    let view = readingView(width: size.width, height: size.height, sample: sample)

    view.text = sample

    let digits = view.subviews.map(\.frame).reduce(CGRect.null) { $0.union($1) }
    #expect(view.subviews.count == sample.count)
    #expect(view.bounds.contains(digits))
    // The rounding of every character to whole points costs a small view the larger share.
    #expect(max(digits.width / size.width, digits.height / size.height) >= 0.9)
  }

  @Test
  func changesTheNumberOfCharactersWithTheSample() {
    let view = readingView()

    view.text = "123.4"
    view.sample = "00:00:00.0"
    view.layoutIfNeeded()

    #expect(view.text.isEmpty)
    #expect(view.subviews.count == 10)
    #expect(view.bounds.contains(view.subviews.map(\.frame).reduce(CGRect.null) { $0.union($1) }))
  }

  @Test
  func drawsTheDigitsFromTheTopEdgeToTheBottomEdgeOfAViewOfItsOwnShape() throws {
    let view = readingView(
      width: (200 * ReadingView.aspectRatio(of: "000.0")).rounded(.up), height: 200)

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

  /// The reading as the clock lays it out, on the clock's background with a margin around it,
  /// which is how OCR gets to see it.
  private func screen(showing text: String, style: UIUserInterfaceStyle = .dark) -> UIView {
    let screen = UIView(frame: CGRect(x: 0, y: 0, width: 1100, height: 750))
    screen.overrideUserInterfaceStyle = style
    screen.backgroundColor = .clockBackground
    let sample = String(text.map { $0.isNumber ? "0" : $0 })
    let view = ReadingView(
      frame: ClockLayout(
        content: screen.bounds, settings: ClockSettings(),
        readingAspectRatio: ReadingView.aspectRatio(of: sample),
        qrCodeClearSpace: QRCodeView.clearSpace
      ).reading ?? .zero)
    view.sample = sample
    screen.addSubview(view)
    screen.updateTraitsIfNeeded()
    view.layoutIfNeeded()
    view.text = text
    return screen
  }

  private func readingView(
    width: Double = 1100, height: Double = 750, sample: String = "000.0"
  ) -> ReadingView {
    let view = ReadingView(frame: CGRect(x: 0, y: 0, width: width, height: height))
    view.sample = sample
    view.layoutIfNeeded()
    return view
  }
}
