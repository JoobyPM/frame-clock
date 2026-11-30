import Foundation

/// Timing of one display refresh as reported by `CADisplayLink`, in media time.
struct FrameTiming {
  /// The vsync that triggered the display-link callback.
  let timestamp: TimeInterval

  /// The next vsync, which is the deadline for committing this frame's content.
  let targetTimestamp: TimeInterval

  /// Media time at which content committed during this callback reaches the screen.
  ///
  /// Core Animation is double-buffered: the render server draws a commit during the refresh
  /// interval after the commit deadline, and the display shows it at the vsync after that.
  var presentationTime: TimeInterval {
    targetTimestamp + (targetTimestamp - timestamp)
  }

  /// Unix time of `presentationTime`, given simultaneous readings of the wall clock and the
  /// media clock.
  func unixPresentationTime(wallClockNow: TimeInterval, mediaTimeNow: TimeInterval)
    -> TimeInterval
  {
    wallClockNow + (presentationTime - mediaTimeNow)
  }
}
