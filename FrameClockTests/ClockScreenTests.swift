import Testing
import UIKit

@testable import FrameClock

/// Carries a refused rotation request out of the system's callback.
@MainActor
private final class Refusal {
  var error: (any Error)?
}

/// Serialized because the tests share the one running app window, and one of them rotates it.
@MainActor
@Suite(.serialized)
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
    let band = try bandView(in: screen)
    _ = try await nextReading(of: reading, differentFrom: "")

    let snapshot = try Snapshot(of: screen)

    let bandEdge = snapshot.pixel(x: Int(band.frame.minX) + 2, y: Int(band.frame.midY))
    let besideTheBand = snapshot.pixel(x: Int(band.innerFrame.minX) + 2, y: Int(band.frame.midY))
    #expect(bandEdge.isBlue || bandEdge.isOrange)
    #expect(besideTheBand.isBlack)
    #expect(snapshot.hasWhitePixel)
  }

  @Test(.timeLimit(.minutes(1)))
  func runningAppDrawsTheBandAlongTheEdgeOfTheScreenAndTheReadingInTheSafeArea() async throws {
    try expectBandAlongTheEdgeAndReadingInTheSafeArea(of: try await runningClockScreen())
  }

  @Test(
    .enabled("an iPad refuses to rotate on request, and has no Dynamic Island to keep clear of") {
      await UIDevice.current.userInterfaceIdiom == .phone
    },
    .timeLimit(.minutes(1)),
    arguments: [true, false])
  func runningAppKeepsTheReadingClearOfTheDynamicIslandOnIPhone(landscape: Bool) async throws {
    let screen = try await runningClockScreen()

    try await rotate(screen, toLandscape: landscape)

    try expectBandAlongTheEdgeAndReadingInTheSafeArea(of: screen)
    #expect(try content(of: screen) != bandView(in: screen).innerFrame)
  }

  @Test(.timeLimit(.minutes(1)))
  func runningAppRoundsTheBandLikeTheCornersOfTheScreen() async throws {
    let screen = try await runningClockScreen()
    let band = try bandView(in: screen)

    guard #available(iOS 26.0, *) else {
      #expect(band.outerCornerRadius == 0)
      return
    }
    #expect(band.outerCornerRadius > 0)
    #expect(band.outerCornerRadius == screen.effectiveRadius(corner: .allCorners))
  }

  @Test(.timeLimit(.minutes(1)))
  func tappingTheScreenRevealsAnInfoButtonThatHidesItselfAgain() async throws {
    let controller = try await runningClockController()
    let button = try infoButton(in: controller.view)

    controller.touchesEnded([], with: nil)

    #expect(button.alpha == 1)
    while button.alpha > 0 {
      try await Task.sleep(for: .milliseconds(50))
    }
  }

  @Test(.timeLimit(.minutes(1)))
  func theInfoButtonOpensTheInfoPanel() async throws {
    let controller = try await runningClockController()
    controller.touchesEnded([], with: nil)

    try infoButton(in: controller.view).sendActions(for: .primaryActionTriggered)
    while controller.presentedViewController == nil {
      try await Task.sleep(for: .milliseconds(10))
    }

    let navigation = try #require(controller.presentedViewController as? UINavigationController)
    #expect(navigation.topViewController is InfoViewController)
    await withCheckedContinuation { continuation in
      controller.dismiss(animated: false) { continuation.resume() }
    }
  }

  @Test(arguments: [
    (1180.0, 820.0),
    (820.0, 1180.0),
    (1080.0, 810.0),
    (1180.0, 200.0),
  ])
  func laysTheBandAroundTheViewAndTheReadingInsideIt(width: Double, height: Double) throws {
    let controller = ClockViewController()
    controller.view.frame = CGRect(x: 0, y: 0, width: width, height: height)
    controller.view.layoutIfNeeded()

    let band = try bandView(in: controller.view)
    #expect(band.frame == controller.view.bounds)
    // A view outside any window has no safe area insets.
    #expect(try content(of: controller.view) == band.innerFrame)
    #expect(try readingView(in: controller.view).frame == expectedReadingFrame(in: controller.view))
  }

  private func expectBandAlongTheEdgeAndReadingInTheSafeArea(of screen: UIView) throws {
    let reading = try readingView(in: screen)

    #expect(try bandView(in: screen).frame == screen.bounds)
    #expect(reading.frame == (try expectedReadingFrame(in: screen)))
    #expect(!reading.frame.isEmpty)
  }

  private func expectedReadingFrame(in screen: UIView) throws -> CGRect {
    ClockLayout(content: try content(of: screen), readingAspectRatio: ReadingView.aspectRatio)
      .reading
  }

  /// What the band and the safe area leave free.
  private func content(of screen: UIView) throws -> CGRect {
    try bandView(in: screen).innerFrame.intersection(screen.bounds.inset(by: screen.safeAreaInsets))
  }

  private func runningClockScreen() async throws -> UIView {
    try await runningClockController().view
  }

  private func runningClockController() async throws -> ClockViewController {
    while true {
      let controllers = UIApplication.shared.connectedScenes
        .compactMap { $0 as? UIWindowScene }
        .flatMap(\.windows)
        .compactMap { $0.rootViewController as? ClockViewController }
      if let controller = controllers.first, controller.view.bounds.width > 0 {
        return controller
      }
      try await Task.sleep(for: .milliseconds(10))
    }
  }

  private func infoButton(in screen: UIView) throws -> UIButton {
    try #require(screen.subviews.compactMap { $0 as? UIButton }.first)
  }

  private func readingView(in screen: UIView) throws -> ReadingView {
    try #require(screen.subviews.compactMap { $0 as? ReadingView }.first)
  }

  private func bandView(in screen: UIView) throws -> SweepBorderView {
    try #require(screen.subviews.compactMap { $0 as? SweepBorderView }.first)
  }

  private func nextReading(of reading: ReadingView, differentFrom previous: String) async throws
    -> String
  {
    while reading.text == previous {
      try await Task.sleep(for: .milliseconds(1))
    }
    return reading.text
  }

  private func rotate(_ screen: UIView, toLandscape landscape: Bool) async throws {
    let scene = try #require(screen.window?.windowScene)
    let refusal = Refusal()
    let deadline = ContinuousClock.now + .seconds(30)
    var settled: (bounds: CGRect, safeAreaInsets: UIEdgeInsets)?
    var unchangedPolls = 0

    // Rotated means the geometry has reached the wanted orientation and then stopped changing.
    while unchangedPolls < 3 {
      if (screen.bounds.width > screen.bounds.height) != landscape {
        // The system refuses a request made while an earlier rotation is still running, so the
        // request is repeated until it is honoured.
        scene.requestGeometryUpdate(
          .iOS(interfaceOrientations: landscape ? .landscapeRight : .portrait)
        ) { error in
          Task { @MainActor in refusal.error = error }
        }
        settled = nil
      } else if let geometry = settled, geometry.bounds == screen.bounds,
        geometry.safeAreaInsets == screen.safeAreaInsets
      {
        unchangedPolls += 1
      } else {
        settled = (screen.bounds, screen.safeAreaInsets)
        unchangedPolls = 0
      }
      try #require(
        ContinuousClock.now < deadline,
        "the screen did not rotate; last refusal: \(String(describing: refusal.error))")
      try await Task.sleep(for: .milliseconds(200))
    }
    screen.layoutIfNeeded()
  }
}
