import Foundation
import Testing

@testable import OCRClock

struct ClockReadingTests {
  @Test(arguments: [
    (0, "000.000"),
    (1, "000.001"),
    (999, "000.999"),
    (1000, "001.000"),
    (12_034, "012.034"),
    (999_999, "999.999"),
    (1_000_000, "000.000"),
    (1_764_517_740_123, "740.123"),
  ])
  func formatsUnixMillisecondsAsWrappedSecondsAndMilliseconds(
    unixMilliseconds: Int, expected: String
  ) {
    #expect(ClockReading.text(unixMilliseconds: unixMilliseconds) == expected)
  }

  // Fractions are multiples of 1/1024 so every input is an exact `Double`.
  @Test(arguments: [
    (0.0, "000.000"),
    (0.5, "000.500"),
    (0.0009765625, "000.000"),
    (999.9990234375, "999.999"),
    (1000.0, "000.000"),
    (1_764_517_740.875, "740.875"),
  ])
  func truncatesUnixTimeToWholeMilliseconds(unixTime: TimeInterval, expected: String) {
    #expect(ClockReading.text(unixTime: unixTime) == expected)
  }
}
