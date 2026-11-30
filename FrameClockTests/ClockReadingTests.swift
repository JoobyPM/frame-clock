import Foundation
import Testing

@testable import FrameClock

struct ClockReadingTests {
  private static let utc = TimeZone(identifier: "UTC")!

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
    #expect(
      ClockReading.text(unixTenths: unixTenths, format: .unixSeconds, timeZone: Self.utc)
        == expected)
  }

  // 17 645 177 474 tenths are 15:49:07.4 on 30 November 2025 in UTC.
  @Test(arguments: [
    (ClockReading.Format.unixSeconds, "747.4"),
    (.seconds, "07.4"),
    (.minutes, "49:07"),
    (.minutesAndTenths, "49:07.4"),
    (.hours, "15:49:07"),
    (.hoursAndTenths, "15:49:07.4"),
  ])
  func writesTheSameMomentInEveryFormat(format: ClockReading.Format, expected: String) {
    #expect(
      ClockReading.text(unixTenths: 17_645_177_474, format: format, timeZone: Self.utc)
        == expected)
  }

  @Test(arguments: [
    // Winter and summer time.
    (17_645_177_474, "Europe/Kyiv", "17:49:07.4"),
    (17_513_712_000, "Europe/Kyiv", "15:00:00.0"),
    (17_645_177_474, "America/Los_Angeles", "07:49:07.4"),
    // A zone that is not a whole number of hours from UTC.
    (17_645_177_474, "Asia/Kolkata", "21:19:07.4"),
    // Midnight.
    (17_645_471_999, "UTC", "23:59:59.9"),
    (17_645_472_000, "UTC", "00:00:00.0"),
    // The start of Unix time was still the day before in America.
    (0, "America/Los_Angeles", "16:00:00.0"),
  ])
  func writesTheTimeOfDayOfTheTimeZoneInTwentyFourHourForm(
    unixTenths: Int, timeZone: String, expected: String
  ) throws {
    let zone = try #require(TimeZone(identifier: timeZone))

    #expect(
      ClockReading.text(unixTenths: unixTenths, format: .hoursAndTenths, timeZone: zone)
        == expected)
  }

  @Test(arguments: ClockReading.Format.allCases)
  func usesOnlyCharactersOfItsAlphabet(format: ClockReading.Format) {
    // A little over a day, in steps that visit every tenth, second, minute and hour.
    let readings = stride(from: 0, to: 900_000, by: 37).map {
      ClockReading.text(unixTenths: $0, format: format, timeZone: Self.utc)
    }

    #expect(readings.allSatisfy { $0.allSatisfy { ClockReading.alphabet.contains($0) } })
  }

  @Test(arguments: ClockReading.Format.allCases)
  func everyReadingHasTheShapeOfTheSample(format: ClockReading.Format) {
    let sample = ClockReading.sample(of: format)

    #expect(sample == ClockReading.text(unixTenths: 0, format: format, timeZone: Self.utc))
    for unixTenths in [1, 17_645_177_474, 17_645_471_999] {
      let text = ClockReading.text(unixTenths: unixTenths, format: format, timeZone: Self.utc)
      #expect(text.map { $0.isNumber ? "0" : $0 } == Array(sample))
    }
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
    #expect(
      ClockReading.text(unixTime: unixTime, format: .unixSeconds, timeZone: Self.utc) == expected)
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

  // 1 December 2025 begins at 1 764 547 200 in UTC.
  @Test(arguments: [
    (1_764_547_199.875, "UTC", "2025-11-30"),
    (1_764_547_200.0, "UTC", "2025-12-01"),
    (1_764_547_199.875, "Europe/Kyiv", "2025-12-01"),
    (1_764_547_200.0, "America/Los_Angeles", "2025-11-30"),
    (1_709_208_000.0, "UTC", "2024-02-29"),
    (0.0, "UTC", "1970-01-01"),
  ])
  func writesTheDateOfATimeZoneAsYearMonthDay(
    unixTime: TimeInterval, timeZone: String, expected: String
  ) throws {
    let zone = try #require(TimeZone(identifier: timeZone))

    #expect(ClockReading.date(unixTime: unixTime, timeZone: zone) == expected)
  }

  @Test(arguments: [1_764_517_740.0, 1_764_517_999.96875, 1_764_518_000.5])
  func wholeSecondsEndInTheDigitsOfTheUnixSecondsReading(unixTime: TimeInterval) {
    let seconds = ClockReading.wholeSeconds(unixTime: unixTime)
    let reading = ClockReading.text(unixTime: unixTime, format: .unixSeconds, timeZone: Self.utc)

    #expect(seconds.suffix(3) == reading.prefix(3))
  }
}
