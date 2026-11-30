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

  @Test(arguments: [0.0, 10.0])
  func paintsSquareCornersWhereTheScreenIsNoRounderThanTheBandIsThick(radius: Double) throws {
    let view = borderView(outerCornerRadius: radius)

    view.show(SecondSweep(unixTime: 2.5))

    let snapshot = try Snapshot(of: view)
    for (x, y) in [(1, 1), (398, 1), (398, 198), (1, 198), (8, 8), (391, 191)] {
      #expect(snapshot.pixel(x: x, y: y).isPainted, "at \(x), \(y)")
    }
    #expect(snapshot.pixel(x: 11, y: 11).isUnpainted)
    #expect(snapshot.pixel(x: 388, y: 188).isUnpainted)
  }

  /// With a 50-point screen corner the 10-point band turns each corner about a point 50 points
  /// in from both edges: its outer edge at radius 50 and its inner edge at radius 40. The probes
  /// lie on the diagonal through the top left corner, at the distances given from that point.
  @Test(arguments: [
    (54.0, false),
    (47.0, true),
    (43.0, true),
    (36.0, false),
  ])
  func roundsItsCornersAboutTheCentresOfTheScreenCorners(distance: Double, painted: Bool) throws {
    let view = borderView(outerCornerRadius: 50)

    view.show(SecondSweep(unixTime: 2.5))

    let offset = Int((50 - distance / 2.0.squareRoot()).rounded())
    let snapshot = try Snapshot(of: view)
    for (x, y) in [(offset, offset), (399 - offset, offset), (399 - offset, 199 - offset)] {
      #expect(snapshot.pixel(x: x, y: y).isPainted == painted, "at \(x), \(y)")
    }
  }

  /// The centre line of that rounded band runs 150 points from the top centre to the start of
  /// the top right corner and 35.3 more to the middle of it, out of 1082.7 in all. At 0.1712 of
  /// a second the leading edge is therefore halfway round that corner. The probes sit 10 degrees
  /// of arc either side of it.
  @Test
  func sweepsRoundACornerAtConstantSpeed() throws {
    let view = borderView(outerCornerRadius: 50)

    view.show(SecondSweep(unixTime: 2.1712))

    let snapshot = try Snapshot(of: view)
    #expect(snapshot.pixel(x: 376, y: 13).isBlue)
    #expect(snapshot.pixel(x: 387, y: 24).isOrange)
  }

  private func borderView(outerCornerRadius: CGFloat = 0) -> SweepBorderView {
    let view = SweepBorderView(frame: CGRect(x: 0, y: 0, width: 400, height: 200))
    view.outerCornerRadius = outerCornerRadius
    view.layoutIfNeeded()
    return view
  }
}
