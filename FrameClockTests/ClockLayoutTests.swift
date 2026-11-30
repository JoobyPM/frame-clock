import CoreGraphics
import Testing

@testable import FrameClock

struct ClockLayoutTests {
  /// A reading four times as wide as it is high, in an area that leaves a 5% margin per side.
  @Test(arguments: [
    (CGRect(x: 0, y: 0, width: 1000, height: 625), CGRect(x: 50, y: 200, width: 900, height: 225)),
    (
      CGRect(x: 20, y: 40, width: 1000, height: 625), CGRect(x: 70, y: 240, width: 900, height: 225)
    ),
    (CGRect(x: 0, y: 0, width: 2000, height: 200), CGRect(x: 640, y: 10, width: 720, height: 180)),
  ])
  func centresTheReadingAsLargeAsTheMarginAllows(content: CGRect, reading: CGRect) {
    let layout = ClockLayout(content: content, readingAspectRatio: 4)

    #expect(layout.reading == reading)
  }

  @Test
  func putsFramesOnWholePoints() {
    let layout = ClockLayout(
      content: CGRect(x: 0.5, y: 0.25, width: 333, height: 777), readingAspectRatio: 3.7)

    #expect(layout.reading == layout.reading.integral)
  }
}
