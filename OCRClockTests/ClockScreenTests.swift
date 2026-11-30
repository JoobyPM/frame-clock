import Testing
import UIKit

@testable import OCRClock

@MainActor
struct ClockScreenTests {
  @Test(.timeLimit(.minutes(1)))
  func runningAppShowsALiveReading() async throws {
    let label = try readingLabel(in: try await runningClockScreen())

    let first = try await nextReading(of: label, differentFrom: nil)
    let second = try await nextReading(of: label, differentFrom: first)

    #expect(first.wholeMatch(of: /\d{3}\.\d{3}/) != nil)
    #expect(second.wholeMatch(of: /\d{3}\.\d{3}/) != nil)
  }

  @Test(.timeLimit(.minutes(1)))
  func runningAppDrawsWhiteDigitsOnABlackBackground() async throws {
    let screen = try await runningClockScreen()
    _ = try await nextReading(of: try readingLabel(in: screen), differentFrom: nil)

    let pixels = try grayscalePixels(of: screen)

    #expect(pixels.first == 0)
    #expect(pixels.last == 0)
    #expect(pixels.max() == 255)
  }

  @Test(
    .timeLimit(.minutes(1)),
    arguments: [
      (1180.0, 820.0),
      (820.0, 1180.0),
      (1080.0, 810.0),
      (1180.0, 200.0),
    ])
  func scalesTheReadingToFillAnyWindowSize(width: Double, height: Double) async throws {
    let controller = ClockViewController()
    controller.view.frame = CGRect(x: 0, y: 0, width: width, height: height)
    controller.view.layoutIfNeeded()
    let label = try readingLabel(in: controller.view)
    _ = try await nextReading(of: label, differentFrom: nil)

    let reading = label.intrinsicContentSize

    #expect(reading.width <= width)
    #expect(reading.height <= height)
    #expect(max(reading.width / width, reading.height / height) >= 0.8)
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

  private func readingLabel(in screen: UIView) throws -> UILabel {
    try #require(screen.subviews.compactMap { $0 as? UILabel }.first)
  }

  private func nextReading(of label: UILabel, differentFrom previous: String?) async throws
    -> String
  {
    while true {
      if let text = label.text, text != previous {
        return text
      }
      try await Task.sleep(for: .milliseconds(1))
    }
  }

  private func grayscalePixels(of view: UIView) throws -> [UInt8] {
    let width = Int(view.bounds.width)
    let height = Int(view.bounds.height)
    // Mid-grey start value: a pixel the view never painted can pass for neither black nor white.
    var pixels = [UInt8](repeating: 127, count: width * height)
    try pixels.withUnsafeMutableBytes { buffer in
      let context = try #require(
        CGContext(
          data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8,
          bytesPerRow: width, space: CGColorSpaceCreateDeviceGray(),
          bitmapInfo: CGImageAlphaInfo.none.rawValue))
      view.layer.render(in: context)
    }
    return pixels
  }
}
