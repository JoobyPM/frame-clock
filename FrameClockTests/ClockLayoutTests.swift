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

  @Test(arguments: ClockSettings.Face.allCases)
  func leavesOutTheDateUnlessItIsWanted(face: ClockSettings.Face) {
    #expect(layout(CGRect(x: 0, y: 0, width: 2000, height: 1000), face: face).date == nil)
  }

  @Test(arguments: ClockSettings.Face.allCases, [true, false])
  func putsFramesOnWholePoints(face: ClockSettings.Face, showsDate: Bool) {
    let layout = ClockLayout(
      content: CGRect(x: 0.5, y: 0.25, width: 333, height: 777),
      settings: ClockSettings(face: face, showsDate: showsDate), readingAspectRatio: 3.7)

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
