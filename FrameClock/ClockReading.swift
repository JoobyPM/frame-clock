import Foundation

/// Formats Unix time as the fixed-width reading shown on screen.
enum ClockReading {
  /// What the digits count. The raw value is the pattern of the reading. It is what is stored
  /// and what the settings show, so it must stay the same from version to version.
  enum Format: String, CaseIterable {
    /// The last three digits of Unix time, which start again every 1000 s (16 min 40 s).
    case unixSeconds = "sss.s"
    // The others show the time of day in a time zone, in 24-hour form.
    case seconds = "ss.s"
    case minutes = "mm:ss"
    case minutesAndTenths = "mm:ss.s"
    case hours = "hh:mm:ss"
    case hoursAndTenths = "hh:mm:ss.s"
  }

  /// Every character a reading can contain.
  static let alphabet = "0123456789.:"

  private static let tenthsPerSecond = 10
  private static let secondsPerMinute = 60
  private static let secondsPerHour = 3600
  private static let secondsPerDay = 86400
  private static let unixSecondsModulus = 1000

  /// A reading of the format's shape. Every reading of one format is equally long, and so,
  /// drawn in fixed-width digits, equally wide.
  static func sample(of format: Format) -> String {
    String(format.rawValue.map { $0.isLetter ? "0" : $0 })
  }

  /// Truncates rather than rounds, so a reading never shows a tenth that has not begun.
  static func text(unixTime: TimeInterval, format: Format, timeZone: TimeZone) -> String {
    text(
      unixTenths: Int((unixTime * Double(tenthsPerSecond)).rounded(.down)), format: format,
      timeZone: timeZone)
  }

  static func text(unixTenths: Int, format: Format, timeZone: TimeZone) -> String {
    precondition(unixTenths >= 0, "Unix time before 1970 has no reading")
    let unixSeconds = unixTenths / tenthsPerSecond
    let tenths = unixTenths % tenthsPerSecond

    let offset = timeZone.secondsFromGMT(
      for: Date(timeIntervalSince1970: TimeInterval(unixSeconds)))
    // West of Greenwich, the first hours of 1970 lie before the start of Unix time.
    let secondOfDay = ((unixSeconds + offset) % secondsPerDay + secondsPerDay) % secondsPerDay
    let hours = secondOfDay / secondsPerHour
    let minutes = secondOfDay / secondsPerMinute % secondsPerMinute
    let seconds = secondOfDay % secondsPerMinute

    return switch format {
    case .unixSeconds: String(format: "%03d.%d", unixSeconds % unixSecondsModulus, tenths)
    case .seconds: String(format: "%02d.%d", seconds, tenths)
    case .minutes: String(format: "%02d:%02d", minutes, seconds)
    case .minutesAndTenths: String(format: "%02d:%02d.%d", minutes, seconds, tenths)
    case .hours: String(format: "%02d:%02d:%02d", hours, minutes, seconds)
    case .hoursAndTenths: String(format: "%02d:%02d:%02d.%d", hours, minutes, seconds, tenths)
    }
  }

  /// Unix time in whole seconds, written out in full. Its last three digits are the seconds of
  /// the `unixSeconds` reading for the same moment.
  static func wholeSeconds(unixTime: TimeInterval) -> String {
    String(Int(unixTime.rounded(.down)))
  }

  /// The date in digits and the time in hours and minutes, in the order, with the separators
  /// and on the 12 or 24-hour clock that the locale uses.
  static func dateAndTime(unixTime: TimeInterval, timeZone: TimeZone, locale: Locale) -> String {
    // A 24-hour clock is written 06:26 and a 12-hour clock 6:26 AM. Left to itself, the style
    // drops the zero from both.
    let countsTwelveHours = [.oneToTwelve, .zeroToEleven].contains(locale.hourCycle)
    return Date(timeIntervalSince1970: unixTime).formatted(
      Date.FormatStyle(date: .numeric, locale: locale, timeZone: timeZone)
        .hour(
          countsTwelveHours
            ? .defaultDigits(amPM: .abbreviated) : .twoDigits(amPM: .abbreviated)
        )
        .minute(.twoDigits))
  }
}
