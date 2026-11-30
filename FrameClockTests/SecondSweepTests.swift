import Foundation
import Testing

@testable import FrameClock

// Fractions are multiples of 1/8 so every input is an exact `Double`.
struct SecondSweepTests {
  @Test(arguments: [
    (0.0, 0.0, true),
    (0.5, 0.5, true),
    (1.25, 0.25, false),
    (1_764_517_740.875, 0.875, true),
    (1_764_517_741.0, 0.0, false),
  ])
  func splitsUnixTimeIntoSecondParityAndProgress(
    unixTime: TimeInterval, progress: Double, isEvenSecond: Bool
  ) {
    let sweep = SecondSweep(unixTime: unixTime)

    #expect(sweep.progress == progress)
    #expect(sweep.isEvenSecond == isEvenSecond)
  }
}
