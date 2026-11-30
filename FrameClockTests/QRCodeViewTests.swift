import Testing
import UIKit

@testable import FrameClock

/// In a 310-point tile each module of the code is 10 points wide: the code is 21 modules across,
/// drawn with a border of one more on each side, inside the 4 modules of clear space. The code
/// itself therefore starts 50 points in from the top left.
@MainActor
struct QRCodeViewTests {
  private static let clearSpace = 40
  private static let codeModules: CGFloat = 23
  private static let tileModules: CGFloat = 31

  @Test(arguments: [UIUserInterfaceStyle.dark, .light])
  func drawsACodeThatAReaderDecodesToTheMessage(style: UIUserInterfaceStyle) throws {
    let view = codeView(style: style)

    for message in ["1764517740", "1764517741", "9999999999"] {
      view.message = message

      #expect(try Snapshot(of: view).qrCodeMessages() == [message])
    }
  }

  @Test(arguments: [UIUserInterfaceStyle.dark, .light])
  func drawsTheModulesInTheColourOfTheDigitsWithClearSpaceAllRound(style: UIUserInterfaceStyle)
    throws
  {
    let view = codeView(style: style)

    view.message = "1764517740"

    let snapshot = try Snapshot(of: view)
    let pixels = (0..<310).flatMap { y in (0..<310).map { x in (x, y) } }
    let inClearSpace = pixels.filter { x, y in
      min(x, y) < Self.clearSpace || max(x, y) >= 310 - Self.clearSpace
    }
    let isGround: (Snapshot.Pixel) -> Bool = { style == .dark ? $0.isBlack : $0.isWhite }
    let isModule: (Snapshot.Pixel) -> Bool = { style == .dark ? $0.isWhite : $0.isBlack }
    #expect(inClearSpace.allSatisfy { isGround(snapshot.pixel(x: $0, y: $1)) })
    #expect(pixels.contains { isModule(snapshot.pixel(x: $0, y: $1)) })
    // The corner of the code is always the corner of a finder pattern, which is a module.
    #expect(isModule(snapshot.pixel(x: 55, y: 55)))
  }

  @Test
  func redrawsTheCodeWhenTheAppearanceChanges() throws {
    let view = codeView(style: .dark)
    view.message = "1764517740"
    #expect(try Snapshot(of: view).pixel(x: 55, y: 55).isWhite)

    view.overrideUserInterfaceStyle = .light
    view.updateTraitsIfNeeded()

    #expect(try Snapshot(of: view).pixel(x: 55, y: 55).isBlack)
    #expect(try Snapshot(of: view).qrCodeMessages() == ["1764517740"])
  }

  @Test(arguments: [(310.0, 310.0), (133.0, 133.0), (301.0, 200.0), (95.5, 400.0)])
  func drawsEveryModuleOnTheSameWholeNumberOfPixels(width: Double, height: Double) throws {
    let view = codeView(width: width, height: height)

    view.message = "1764517740"
    view.layoutIfNeeded()

    let code = try #require(view.subviews.first)
    let scale = view.traitCollection.displayScale
    // Rounded to cancel the error of converting pixels to points and back.
    let modulePixels = (code.frame.width * scale / Self.codeModules * 1000).rounded() / 1000
    #expect(modulePixels == modulePixels.rounded())
    #expect(abs(code.frame.minX * scale - (code.frame.minX * scale).rounded()) < 0.001)
    #expect(abs(code.frame.minY * scale - (code.frame.minY * scale).rounded()) < 0.001)
    #expect(code.frame.width == code.frame.height)
    #expect(abs(code.frame.midX - view.bounds.midX) <= 1 / scale)
    #expect(abs(code.frame.midY - view.bounds.midY) <= 1 / scale)
    // The modules are as large as they can be with the clear space still around them.
    let shortSidePixels = min(width, height) * scale
    #expect(modulePixels * Self.tileModules <= shortSidePixels)
    #expect((modulePixels + 1) * Self.tileModules > shortSidePixels)
  }

  @Test
  func showsNoCodeForAMessageThatIsTooLongForOne() throws {
    let view = codeView(style: .light)

    view.message = String(repeating: "7", count: 8000)

    let snapshot = try Snapshot(of: view)
    #expect((0..<310).allSatisfy { snapshot.pixel(x: $0, y: $0).isWhite })
  }

  private func codeView(
    width: Double = 310, height: Double = 310, style: UIUserInterfaceStyle = .dark
  ) -> QRCodeView {
    let view = QRCodeView(frame: CGRect(x: 0, y: 0, width: width, height: height))
    view.overrideUserInterfaceStyle = style
    view.updateTraitsIfNeeded()
    view.layoutIfNeeded()
    return view
  }
}
