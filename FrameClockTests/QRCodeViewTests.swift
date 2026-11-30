import Testing
import UIKit

@testable import FrameClock

/// In a 290-point view each module of the code is 10 points wide: the code is 21 modules across
/// and has 4 modules of clear space on every side. The code itself therefore starts 40 points
/// in from the top left.
@MainActor
struct QRCodeViewTests {
  private static let clearSpace = 40
  private static let codeModules: CGFloat = 23
  private static let tileModules: CGFloat = 29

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
    let pixels = (0..<290).flatMap { y in (0..<290).map { x in (x, y) } }
    // The snapshot blends each module into its neighbours, which the screen does not, so the
    // probes keep half a module away from the code.
    let inClearSpace = pixels.filter { x, y in
      min(x, y) < Self.clearSpace - 5 || max(x, y) >= 290 - Self.clearSpace + 5
    }
    let isGround: (Snapshot.Pixel) -> Bool = { style == .dark ? $0.isBlack : $0.isWhite }
    let isModule: (Snapshot.Pixel) -> Bool = { style == .dark ? $0.isWhite : $0.isBlack }
    #expect(inClearSpace.allSatisfy { isGround(snapshot.pixel(x: $0, y: $1)) })
    #expect(pixels.contains { isModule(snapshot.pixel(x: $0, y: $1)) })
    // The corner of the code is always the corner of a finder pattern, which is a module.
    #expect(isModule(snapshot.pixel(x: 45, y: 45)))
  }

  @Test
  func tellsHowMuchClearSpaceTheCodeHasForItsSide() throws {
    let view = codeView(style: .light)

    view.message = "1764517740"

    // 40 points of clear space on each side of a code of 210.
    #expect(abs(QRCodeView.clearSpace - 40.0 / 210) < 0.0001)
    let snapshot = try Snapshot(of: view)
    #expect(snapshot.pixel(x: 35, y: 45).isWhite)
    #expect(snapshot.pixel(x: 45, y: 45).isBlack)
    #expect(snapshot.pixel(x: 244, y: 45).isBlack)
    #expect(snapshot.pixel(x: 255, y: 45).isWhite)
  }

  @Test
  func redrawsTheCodeWhenTheAppearanceChanges() throws {
    let view = codeView(style: .dark)
    view.message = "1764517740"
    #expect(try Snapshot(of: view).pixel(x: 45, y: 45).isWhite)

    view.overrideUserInterfaceStyle = .light
    view.updateTraitsIfNeeded()

    #expect(try Snapshot(of: view).pixel(x: 45, y: 45).isBlack)
    #expect(try Snapshot(of: view).qrCodeMessages() == ["1764517740"])
  }

  @Test(arguments: [(290.0, 290.0), (133.0, 133.0), (301.0, 200.0), (95.5, 400.0)])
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
    #expect((0..<290).allSatisfy { snapshot.pixel(x: $0, y: $0).isWhite })
  }

  private func codeView(
    width: Double = 290, height: Double = 290, style: UIUserInterfaceStyle = .dark
  ) -> QRCodeView {
    let view = QRCodeView(frame: CGRect(x: 0, y: 0, width: width, height: height))
    view.overrideUserInterfaceStyle = style
    view.updateTraitsIfNeeded()
    view.layoutIfNeeded()
    return view
  }
}
