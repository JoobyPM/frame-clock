import Testing
import UIKit

@testable import FrameClock

@MainActor
struct ClockScreenTests {
  @Test(.timeLimit(.minutes(1)))
  func runningAppShowsALiveReading() async throws {
    let reading = try readingView(in: try await runningClockScreen())

    let first = try await nextReading(of: reading, differentFrom: "")
    let second = try await nextReading(of: reading, differentFrom: first)

    #expect(first.wholeMatch(of: /\d{3}\.\d/) != nil)
    #expect(second.wholeMatch(of: /\d{3}\.\d/) != nil)
  }

  @Test(.timeLimit(.minutes(1)))
  func runningAppDrawsWhiteDigitsOnBlackInsideAColouredBand() async throws {
    let screen = try await runningClockScreen()
    let reading = try readingView(in: screen)
    _ = try await nextReading(of: reading, differentFrom: "")

    let snapshot = try Snapshot(of: screen)

    let bandEdge = snapshot.pixel(x: 2, y: Int(screen.bounds.midY))
    let digitAreaCorner = snapshot.pixel(
      x: Int(reading.frame.minX) + 2, y: Int(reading.frame.minY) + 2)
    #expect(bandEdge.isBlue || bandEdge.isOrange)
    #expect(digitAreaCorner.isBlack)
    #expect(snapshot.hasWhitePixel)
  }

  @Test(arguments: [
    (1180.0, 820.0),
    (820.0, 1180.0),
    (1080.0, 810.0),
    (1180.0, 200.0),
  ])
  func givesTheReadingAllTheSpaceInsideTheBand(width: Double, height: Double) throws {
    let controller = ClockViewController()
    controller.view.frame = CGRect(x: 0, y: 0, width: width, height: height)
    controller.view.layoutIfNeeded()

    let reading = try readingView(in: controller.view)
    let band = try #require(controller.view.subviews.compactMap { $0 as? SweepBorderView }.first)
    #expect(band.frame == controller.view.bounds)
    #expect(reading.frame == band.innerFrame)
  }

  private func runningClockScreen() async throws -> UIView {
    while true {
      let controllers = UIApplication.shared.connectedScenes
        .compactMap { $0 as? UIWindowScene }
        .flatMap(\.windows)
        .compactMap { $0.rootViewController as? ClockViewController }
      if let screen = controllers.first?.view, screen.bounds.width > 0 {
        return screen
      }
      try await Task.sleep(for: .milliseconds(10))
    }
  }

  private func readingView(in screen: UIView) throws -> ReadingView {
    try #require(screen.subviews.compactMap { $0 as? ReadingView }.first)
  }

  private func nextReading(of reading: ReadingView, differentFrom previous: String) async throws
    -> String
  {
    while reading.text == previous {
      try await Task.sleep(for: .milliseconds(1))
    }
    return reading.text
  }
}
