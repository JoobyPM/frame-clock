import Testing
import UIKit

@testable import FrameClock

/// A 400 x 200 view gets a 10-point band. The band's centre line is 1160 points long and starts
/// at (200, 5), so the probes below sit 4 points either side of where the leading edge must be.
@MainActor
struct SweepBorderViewTests {
  @Test(arguments: [
    (0.10, 312, 5, 320, 5),
    (0.25, 395, 96, 395, 104),
    (0.50, 204, 195, 196, 195),
    (0.75, 5, 104, 5, 96),
    (0.90, 80, 5, 88, 5),
  ])
  func sweepsClockwiseFromTheTopCentreAtConstantSpeed(
    progress: Double, sweptX: Int, sweptY: Int, unsweptX: Int, unsweptY: Int
  ) throws {
    let view = borderView()

    view.show(SecondSweep(unixTime: 2 + progress))

    let snapshot = try Snapshot(of: view)
    #expect(snapshot.pixel(x: sweptX, y: sweptY).isBlue)
    #expect(snapshot.pixel(x: unsweptX, y: unsweptY).isOrange)
  }

  @Test(arguments: [(2.5, true), (3.5, false)])
  func alternatesBlueAndOrangeEachSecond(unixTime: TimeInterval, sweepsBlue: Bool) throws {
    let view = borderView()

    view.show(SecondSweep(unixTime: unixTime))

    let snapshot = try Snapshot(of: view)
    let swept = snapshot.pixel(x: 395, y: 50)
    let unswept = snapshot.pixel(x: 5, y: 50)
    #expect(swept.isBlue == sweepsBlue)
    #expect(swept.isOrange == !sweepsBlue)
    #expect(unswept.isBlue == !sweepsBlue)
    #expect(unswept.isOrange == sweepsBlue)
  }

  @Test
  func leavesEverythingInsideTheBandUnpainted() throws {
    let view = borderView()

    view.show(SecondSweep(unixTime: 2.5))

    let snapshot = try Snapshot(of: view)
    #expect(view.innerFrame == CGRect(x: 10, y: 10, width: 380, height: 180))
    #expect(snapshot.pixel(x: 8, y: 100).isOrange)
    #expect(snapshot.pixel(x: 12, y: 100).isUnpainted)
    #expect(snapshot.pixel(x: 200, y: 100).isUnpainted)
  }

  private func borderView() -> SweepBorderView {
    let view = SweepBorderView(frame: CGRect(x: 0, y: 0, width: 400, height: 200))
    view.layoutIfNeeded()
    return view
  }
}
