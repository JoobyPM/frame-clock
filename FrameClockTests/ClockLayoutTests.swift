import Testing
import UIKit

@testable import FrameClock

struct ClockLayoutTests {
  private static let bounds = CGRect(x: 0, y: 0, width: 800, height: 400)

  @Test(arguments: [
    (
      UIUserInterfaceIdiom.pad, UIEdgeInsets(top: 24, left: 0, bottom: 20, right: 0),
      CGRect(x: 0, y: 0, width: 800, height: 400)
    ),
    (
      UIUserInterfaceIdiom.phone, UIEdgeInsets(top: 0, left: 62, bottom: 21, right: 62),
      CGRect(x: 62, y: 0, width: 676, height: 379)
    ),
    (
      UIUserInterfaceIdiom.phone, UIEdgeInsets(top: 62, left: 0, bottom: 34, right: 0),
      CGRect(x: 0, y: 62, width: 800, height: 304)
    ),
  ])
  func usesTheWholeScreenOnIPadAndTheSafeAreaOnIPhone(
    idiom: UIUserInterfaceIdiom, safeAreaInsets: UIEdgeInsets, expected: CGRect
  ) {
    let frame = ClockLayout.clockFrame(
      in: Self.bounds, safeAreaInsets: safeAreaInsets, idiom: idiom)

    #expect(frame == expected)
  }
}
