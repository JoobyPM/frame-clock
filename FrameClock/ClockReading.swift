import Foundation

/// Formats Unix time as the fixed-width `SSS.d` reading shown on screen.
enum ClockReading {
  /// Every character a reading can contain.
  static let alphabet = "0123456789."

  private static let tenthsPerSecond = 10

  /// Three digits of seconds, so the reading wraps every 1000 s (16 min 40 s).
  private static let secondsModulus = 1000

  /// Truncates rather than rounds, so a reading never shows a tenth that has not begun.
  static func text(unixTime: TimeInterval) -> String {
    text(unixTenths: Int((unixTime * Double(tenthsPerSecond)).rounded(.down)))
  }

  /// Unix time in whole seconds, written out in full. Its last three digits are the seconds of
  /// the reading for the same moment.
  static func wholeSeconds(unixTime: TimeInterval) -> String {
    String(Int(unixTime.rounded(.down)))
  }

  /// The calendar date in the given time zone as year, month and day, like `2025-11-30`: the
  /// same digits in the same order whatever the language and calendar of the device.
  static func date(unixTime: TimeInterval, timeZone: TimeZone) -> String {
    Date(timeIntervalSince1970: unixTime)
      .formatted(Date.ISO8601FormatStyle(timeZone: timeZone).year().month().day())
  }

  static func text(unixTenths: Int) -> String {
    precondition(unixTenths >= 0, "Unix time before 1970 has no SSS.d reading")
    let seconds = unixTenths / tenthsPerSecond % secondsModulus
    let tenths = unixTenths % tenthsPerSecond
    return String(format: "%03d.%d", seconds, tenths)
  }
}
