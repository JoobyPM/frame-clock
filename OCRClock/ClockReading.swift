import Foundation

/// Formats Unix time as the fixed-width `SSS.mmm` reading shown on screen.
enum ClockReading {
  private static let millisecondsPerSecond = 1000

  /// Three digits of seconds, so the reading wraps every 1000 s (16 min 40 s).
  private static let secondsModulus = 1000

  /// Truncates rather than rounds, so a reading never shows a millisecond that has not begun.
  static func text(unixTime: TimeInterval) -> String {
    text(unixMilliseconds: Int((unixTime * Double(millisecondsPerSecond)).rounded(.down)))
  }

  static func text(unixMilliseconds: Int) -> String {
    precondition(unixMilliseconds >= 0, "Unix time before 1970 has no SSS.mmm reading")
    let seconds = unixMilliseconds / millisecondsPerSecond % secondsModulus
    let milliseconds = unixMilliseconds % millisecondsPerSecond
    return String(format: "%03d.%03d", seconds, milliseconds)
  }
}
