import CoreGraphics
import Testing

@testable import FrameClock

/// Every case uses a reading four times as wide as it is high and a QR code that needs half its
/// own side as clear space all round, so a code with its clear space is twice as wide as the
/// code. The layout keeps a margin of 5% of each side, and a gap of 5% of the short side under
/// the date.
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

  /// The clear space of the code is margin enough, so it reaches to the edge of the content.
  @Test(arguments: [
    (CGRect(x: 0, y: 0, width: 1000, height: 400), CGRect(x: 300, y: 0, width: 400, height: 400)),
    (CGRect(x: 0, y: 0, width: 400, height: 1000), CGRect(x: 0, y: 300, width: 400, height: 400)),
  ])
  func centresTheCodeWithItsClearSpaceReachingTheEdge(content: CGRect, qrCode: CGRect) {
    let layout = layout(content, face: .qrCode)

    #expect(layout.qrCode == qrCode)
    #expect(layout.reading == nil)
  }

  /// Under the digits come the clear space of the code and the code. The three are centred, and
  /// the clear space under the code ends at the edge of the content.
  @Test(arguments: [
    // Room to spare below the digits: a code of 270 points with 135 of clear space.
    (
      CGRect(x: 0, y: 0, width: 1000, height: 900),
      CGRect(x: 50, y: 135, width: 900, height: 225),
      CGRect(x: 230, y: 360, width: 540, height: 540)
    ),
    // The same, away from the origin.
    (
      CGRect(x: 20, y: 40, width: 1000, height: 900),
      CGRect(x: 70, y: 175, width: 900, height: 225),
      CGRect(x: 250, y: 400, width: 540, height: 540)
    ),
    // A tall screen: the width limits the code, whose clear space fills it.
    (
      CGRect(x: 0, y: 0, width: 400, height: 1000),
      CGRect(x: 20, y: 305, width: 360, height: 90), CGRect(x: 0, y: 395, width: 400, height: 400)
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

    // The code keeps 30% of the 360 points of height, 108 points, with 54 of clear space.
    #expect(layout.qrCode == CGRect(x: 392, y: 184, width: 216, height: 216))
    #expect(layout.reading == CGRect(x: 240, y: 54, width: 520, height: 130))
  }

  /// To the right of the digits come the clear space of the code and the code, which is as high
  /// as the digits. The three are centred and as large as the width or the height allows.
  @Test(arguments: [
    // The width decides: the clear space of the code ends at the right edge.
    (
      CGRect(x: 0, y: 0, width: 1300, height: 400), false,
      CGRect(x: 100, y: 100, width: 800, height: 200), CGRect(x: 900, y: 0, width: 400, height: 400)
    ),
    // The height decides: the clear space of the code fills it.
    (
      CGRect(x: 0, y: 0, width: 3000, height: 400), false,
      CGRect(x: 950, y: 100, width: 800, height: 200),
      CGRect(x: 1750, y: 0, width: 400, height: 400)
    ),
    // Under the date, which the clear space of the code stays clear of.
    (
      CGRect(x: 0, y: 0, width: 2600, height: 1000), true,
      CGRect(x: 200, y: 375, width: 1600, height: 400),
      CGRect(x: 1800, y: 175, width: 800, height: 800)
    ),
  ])
  func putsTheCodeToTheRightOfDigitsOfItsOwnHeight(
    content: CGRect, showsDate: Bool, reading: CGRect, qrCode: CGRect
  ) {
    let layout = layout(
      content, ClockSettings(face: .digitsAndQRCode, qrCodePosition: .right, showsDate: showsDate))

    #expect(layout.reading == reading)
    #expect(layout.qrCode == qrCode)
    // Half of the frame of the code is the code itself.
    #expect(layout.reading?.height == layout.qrCode.map { $0.height / 2 })
  }

  @Test(arguments: [ClockSettings.Face.digits, .qrCode])
  func ignoresThePositionOfTheCodeUnlessBothAreShown(face: ClockSettings.Face) {
    let content = CGRect(x: 0, y: 0, width: 1000, height: 400)

    #expect(
      layout(content, ClockSettings(face: face, qrCodePosition: .right))
        == layout(content, face: face))
  }

  /// The date takes a strip a tenth of the short side high at the top, and the face is laid
  /// out in what is left below the strip and a gap. The clear space of a code may fill the gap.
  @Test(arguments: [
    (
      ClockSettings.Face.digits,
      CGRect(x: 100, y: 465, width: 1800, height: 450) as CGRect?, nil as CGRect?
    ),
    (.qrCode, nil, CGRect(x: 490, y: 180, width: 1020, height: 1020)),
    (
      .digitsAndQRCode,
      CGRect(x: 310, y: 315, width: 1380, height: 345),
      CGRect(x: 730, y: 660, width: 540, height: 540)
    ),
  ])
  func putsTheDateAboveTheFace(face: ClockSettings.Face, reading: CGRect?, qrCode: CGRect?) {
    let layout = layout(
      CGRect(x: 0, y: 0, width: 2000, height: 1200), face: face, showsDate: true)

    #expect(layout.date == CGRect(x: 100, y: 60, width: 1800, height: 120))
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
    let layout = layout(
      CGRect(x: 0, y: 0, width: 2000, height: 1000),
      ClockSettings(showsDate: true, dateSize: size))

    #expect(layout.date == CGRect(x: 100, y: 50, width: 1800, height: height))
    #expect(layout.reading == CGRect(x: 100, y: readingTop, width: 1800, height: 450))
  }

  @Test(arguments: ClockSettings.Face.allCases)
  func leavesOutTheDateUnlessItIsWanted(face: ClockSettings.Face) {
    #expect(layout(CGRect(x: 0, y: 0, width: 2000, height: 1000), face: face).date == nil)
  }

  /// Whatever the screen and the settings, nothing is drawn outside the margins except the
  /// clear space of the code, the code keeps its clear space from everything else, and every
  /// frame is on whole points.
  @Test(
    arguments: [
      CGRect(x: 0, y: 0, width: 362, height: 700),
      CGRect(x: 0, y: 0, width: 750, height: 330),
      CGRect(x: 41, y: 41, width: 1098, height: 738),
      CGRect(x: 0.5, y: 0.25, width: 333, height: 777),
      CGRect(x: 0, y: 0, width: 300, height: 300),
    ], [3.0, 4.0, 7.0])
  func keepsEveryPartInsideTheContentAndTheCodeClearOfTheRest(
    content: CGRect, aspectRatio: Double
  ) {
    for face in ClockSettings.Face.allCases {
      for position in ClockSettings.QRCodePosition.allCases {
        for showsDate in [false, true] {
          let settings = ClockSettings(
            face: face, qrCodePosition: position, showsDate: showsDate, dateSize: .large)
          let layout = ClockLayout(
            content: content, settings: settings, readingAspectRatio: aspectRatio,
            qrCodeClearSpace: 0.5)
          let frames = [layout.date, layout.reading, layout.qrCode].compactMap { $0 }

          // Rounding to whole points may move an edge by half a point.
          let reach = content.insetBy(dx: -0.5, dy: -0.5)
          #expect(frames.allSatisfy { $0 == $0.integral }, "\(settings)")
          #expect(frames.allSatisfy { reach.contains($0) }, "\(settings)")
          #expect(frames.allSatisfy { $0.width > 0 && $0.height > 0 }, "\(settings)")
          if let qrCode = layout.qrCode {
            let others = [layout.date, layout.reading].compactMap { $0 }
            #expect(
              others.allSatisfy { !$0.insetBy(dx: 1, dy: 1).intersects(qrCode) }, "\(settings)")
          }
        }
      }
    }
  }

  private func layout(
    _ content: CGRect, face: ClockSettings.Face, showsDate: Bool = false
  ) -> ClockLayout {
    layout(content, ClockSettings(face: face, showsDate: showsDate))
  }

  private func layout(_ content: CGRect, _ settings: ClockSettings) -> ClockLayout {
    ClockLayout(
      content: content, settings: settings, readingAspectRatio: 4, qrCodeClearSpace: 0.5)
  }
}
