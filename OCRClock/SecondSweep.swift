import Foundation

/// Where the border sweep stands at a given instant.
struct SecondSweep {
  /// Elapsed fraction of the current second, from 0 up to but not including 1.
  let progress: Double

  /// Selects which of the two alternating colours is sweeping. 1000 is even, so this always
  /// matches the last seconds digit of the reading.
  let isEvenSecond: Bool

  init(unixTime: TimeInterval) {
    let second = unixTime.rounded(.down)
    progress = unixTime - second
    isEvenSecond = Int(second).isMultiple(of: 2)
  }
}
