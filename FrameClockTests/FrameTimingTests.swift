import Foundation
import Testing

@testable import FrameClock

// Every value is a multiple of a power of two so the expectations are exact.
struct FrameTimingTests {
  @Test(arguments: [
    (100.0, 100.015625, 100.03125),
    (100.0, 100.0078125, 100.015625),
    (100.0, 100.03125, 100.0625),
  ])
  func presentsOneRefreshIntervalAfterTheCommitDeadline(
    timestamp: TimeInterval, targetTimestamp: TimeInterval, expected: TimeInterval
  ) {
    let frame = FrameTiming(timestamp: timestamp, targetTimestamp: targetTimestamp)

    #expect(frame.presentationTime == expected)
  }

  @Test(arguments: [
    (1_764_517_740.0, 100.0, 1_764_517_740.5),
    (1_764_517_740.125, 100.125, 1_764_517_740.5),
    (1_764_517_741.0, 101.0, 1_764_517_740.5),
  ])
  func convertsPresentationTimeToUnixTime(
    wallClockNow: TimeInterval, mediaTimeNow: TimeInterval, expected: TimeInterval
  ) {
    let frame = FrameTiming(timestamp: 100.0, targetTimestamp: 100.25)

    let unixTime = frame.unixPresentationTime(
      wallClockNow: wallClockNow, mediaTimeNow: mediaTimeNow)

    #expect(unixTime == expected)
  }
}
