import CoreGraphics
import Testing

@testable import FrameClock

/// Every case uses a reading four times as wide as it is high. The layout keeps a margin of 5%
/// of each side and a gap of 5% of the short side.
struct ClockLayoutTests {
  @Test(arguments: [
    (CGRect(x: 0, y: 0, width: 1000, height: 625), CGRect(x: 50, y: 200, width: 900, height: 225)),
    (
      CGRect(x: 20, y: 40, width: 1000, height: 625), CGRect(x: 70, y: 240, width: 900, height: 225)
    ),
    (CGRect(x: 0, y: 0, width: 2000, height: 200), CGRect(x: 640, y: 10, width: 720, height: 180)),
  ])
  func centresTheDigitsAsLargeAsTheMarginAllows(content: CGRect, reading: CGRect) {
    let layout = layout(content, face: .digits)

    #expect(layout.reading == reading)
    #expect(layout.qrCode == nil)
  }

  @Test(arguments: [
    (CGRect(x: 0, y: 0, width: 1000, height: 400), CGRect(x: 320, y: 20, width: 360, height: 360)),
    (CGRect(x: 0, y: 0, width: 400, height: 1000), CGRect(x: 20, y: 320, width: 360, height: 360)),
  ])
  func centresTheCodeAsLargeAsTheMarginAllows(content: CGRect, qrCode: CGRect) {
    let layout = layout(content, face: .qrCode)

    #expect(layout.qrCode == qrCode)
    #expect(layout.reading == nil)
  }

  @Test(arguments: [
    // Room to spare below the digits: the code takes it all.
    (
      CGRect(x: 0, y: 0, width: 1000, height: 900),
      CGRect(x: 50, y: 45, width: 900, height: 225), CGRect(x: 230, y: 315, width: 540, height: 540)
    ),
    // A tall screen: the code is as wide as the digits and the pair is centred.
    (
      CGRect(x: 0, y: 0, width: 400, height: 1000),
      CGRect(x: 20, y: 265, width: 360, height: 90), CGRect(x: 20, y: 375, width: 360, height: 360)
    ),
  ])
  func putsTheCodeUnderDigitsOfUnchangedSize(content: CGRect, reading: CGRect, qrCode: CGRect) {
    let layout = layout(content, face: .digitsAndQRCode)

    #expect(layout.reading == reading)
    #expect(layout.qrCode == qrCode)
    #expect(layout.reading?.size == self.layout(content, face: .digits).reading?.size)
  }

  @Test
  func shrinksTheDigitsOnlyToKeepTheCodeLargeEnoughToScan() {
    let layout = layout(CGRect(x: 0, y: 0, width: 1000, height: 400), face: .digitsAndQRCode)

    // The code keeps 40% of the 360 points of height; the digits get the rest, less the gap.
    #expect(layout.qrCode == CGRect(x: 428, y: 236, width: 144, height: 144))
    #expect(layout.reading == CGRect(x: 108, y: 20, width: 784, height: 196))
  }

  /// To the right of the digits the code is as high as they are, and the pair is as large as
  /// the width or the height allows.
  @Test(arguments: [
    // The width decides: 704 + 20 + 176 points fill the 900 that are free.
    (
      CGRect(x: 0, y: 0, width: 1000, height: 400), false,
      CGRect(x: 50, y: 112, width: 704, height: 176),
      CGRect(x: 774, y: 112, width: 176, height: 176)
    ),
    // The height decides, and the pair is centred.
    (
      CGRect(x: 0, y: 0, width: 3000, height: 400), false,
      CGRect(x: 590, y: 20, width: 1440, height: 360),
      CGRect(x: 2050, y: 20, width: 360, height: 360)
    ),
    // Under the date.
    (
      CGRect(x: 0, y: 0, width: 2000, height: 1000), true,
      CGRect(x: 100, y: 400, width: 1400, height: 350),
      CGRect(x: 1550, y: 400, width: 350, height: 350)
    ),
  ])
  func putsTheCodeToTheRightOfDigitsOfItsOwnHeight(
    content: CGRect, showsDate: Bool, reading: CGRect, qrCode: CGRect
  ) {
    let layout = ClockLayout(
      content: content,
      settings: ClockSettings(
        face: .digitsAndQRCode, qrCodePosition: .right, showsDate: showsDate),
      readingAspectRatio: 4)

    #expect(layout.reading == reading)
    #expect(layout.qrCode == qrCode)
  }

  @Test(arguments: [ClockSettings.Face.digits, .qrCode])
  func ignoresThePositionOfTheCodeUnlessBothAreShown(face: ClockSettings.Face) {
    let content = CGRect(x: 0, y: 0, width: 1000, height: 400)

    let layout = ClockLayout(
      content: content, settings: ClockSettings(face: face, qrCodePosition: .right),
      readingAspectRatio: 4)

    #expect(layout == self.layout(content, face: face))
  }

  /// The date takes a strip a tenth of the short side high at the top, and the face is laid
  /// out in what is left below the strip and a gap.
  @Test(arguments: [
    (
      ClockSettings.Face.digits,
      CGRect(x: 100, y: 350, width: 1800, height: 450) as CGRect?, nil as CGRect?
    ),
    (.qrCode, nil, CGRect(x: 625, y: 200, width: 750, height: 750)),
    (
      .digitsAndQRCode,
      CGRect(x: 200, y: 200, width: 1600, height: 400),
      CGRect(x: 850, y: 650, width: 300, height: 300)
    ),
  ])
  func putsTheDateAboveTheFace(face: ClockSettings.Face, reading: CGRect?, qrCode: CGRect?) {
    let layout = layout(
      CGRect(x: 0, y: 0, width: 2000, height: 1000), face: face, showsDate: true)

    #expect(layout.date == CGRect(x: 100, y: 50, width: 1800, height: 100))
    #expect(layout.reading == reading)
    #expect(layout.qrCode == qrCode)
  }

  @Test(arguments: [
    (ClockSettings.DateSize.small, 70.0, 335.0),
    (.medium, 100.0, 350.0),
    (.large, 140.0, 370.0),
  ])
  func givesTheDateTheChosenShareOfTheShortSide(
    size: ClockSettings.DateSize, height: Double, readingTop: Double
  ) {
    let layout = ClockLayout(
      content: CGRect(x: 0, y: 0, width: 2000, height: 1000),
      settings: ClockSettings(showsDate: true, dateSize: size), readingAspectRatio: 4)

    #expect(layout.date == CGRect(x: 100, y: 50, width: 1800, height: height))
    #expect(layout.reading == CGRect(x: 100, y: readingTop, width: 1800, height: 450))
  }

  @Test(arguments: ClockSettings.Face.allCases)
  func leavesOutTheDateUnlessItIsWanted(face: ClockSettings.Face) {
    #expect(layout(CGRect(x: 0, y: 0, width: 2000, height: 1000), face: face).date == nil)
  }

  @Test(arguments: ClockSettings.Face.allCases, ClockSettings.QRCodePosition.allCases)
  func putsFramesOnWholePoints(face: ClockSettings.Face, position: ClockSettings.QRCodePosition) {
    let layout = ClockLayout(
      content: CGRect(x: 0.5, y: 0.25, width: 333, height: 777),
      settings: ClockSettings(face: face, qrCodePosition: position, showsDate: true),
      readingAspectRatio: 3.7)

    for frame in [layout.date, layout.reading, layout.qrCode].compactMap({ $0 }) {
      #expect(frame == frame.integral)
    }
  }

  private func layout(
    _ content: CGRect, face: ClockSettings.Face, showsDate: Bool = false
  ) -> ClockLayout {
    ClockLayout(
      content: content, settings: ClockSettings(face: face, showsDate: showsDate),
      readingAspectRatio: 4)
  }
}
