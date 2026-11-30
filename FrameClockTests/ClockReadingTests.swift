import Foundation
import Testing

@testable import FrameClock

struct ClockReadingTests {
  @Test(arguments: [
    (0, "000.0"),
    (1, "000.1"),
    (9, "000.9"),
    (10, "001.0"),
    (123, "012.3"),
    (9_999, "999.9"),
    (10_000, "000.0"),
    (17_645_177_401, "740.1"),
  ])
  func formatsUnixTenthsAsWrappedSecondsAndTenths(unixTenths: Int, expected: String) {
    #expect(ClockReading.text(unixTenths: unixTenths) == expected)
  }

  @Test
  func usesOnlyCharactersOfItsAlphabet() {
    let wrapPeriodInTenths = 10_000

    let readings = (0..<wrapPeriodInTenths).map(ClockReading.text(unixTenths:))

    #expect(readings.allSatisfy { $0.allSatisfy { ClockReading.alphabet.contains($0) } })
  }

  // Fractions are multiples of 1/32 so every input is an exact `Double`.
  @Test(arguments: [
    (0.0, "000.0"),
    (0.5, "000.5"),
    (0.09375, "000.0"),
    (999.96875, "999.9"),
    (1000.0, "000.0"),
    (1_764_517_740.875, "740.8"),
  ])
  func truncatesUnixTimeToWholeTenths(unixTime: TimeInterval, expected: String) {
    #expect(ClockReading.text(unixTime: unixTime) == expected)
  }

  @Test(arguments: [
    (0.0, "0"),
    (999.96875, "999"),
    (1_764_517_740.0, "1764517740"),
    (1_764_517_740.96875, "1764517740"),
  ])
  func truncatesUnixTimeToWholeSeconds(unixTime: TimeInterval, expected: String) {
    #expect(ClockReading.wholeSeconds(unixTime: unixTime) == expected)
  }

  @Test(arguments: [1_764_517_740.0, 1_764_517_999.96875, 1_764_518_000.5])
  func wholeSecondsEndInTheDigitsOfTheReading(unixTime: TimeInterval) {
    let seconds = ClockReading.wholeSeconds(unixTime: unixTime)

    #expect(seconds.suffix(3) == ClockReading.text(unixTime: unixTime).prefix(3))
  }
}
