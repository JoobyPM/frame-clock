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
  @Test(.timeLimit(.minutes(1)), arguments: ClockReading.Format.allCases)
  func runningAppShowsALiveReadingInTheChosenFormat(format: ClockReading.Format) async throws {
    let controller = try await runningClockController()
    let settings = ClockSettings(format: format)
    controller.settings = settings
    defer { controller.settings = ClockSettings() }
    controller.view.layoutIfNeeded()
    let reading = try readingView(in: controller.view)

    let first = try await nextReading(of: reading, differentFrom: "")
    let second = try await nextReading(of: reading, differentFrom: first)

    let shape = Array(ClockReading.sample(of: format))
    #expect(first.map { $0.isNumber ? "0" : $0 } == shape)
    #expect(second.map { $0.isNumber ? "0" : $0 } == shape)
    #expect(reading.frame == (try expectedLayout(in: controller.view, settings: settings).reading))
  }

  // The hours and minutes can only disagree if the minute ends between the two readings of the
  // time, so the test takes them again if they do.
  @Test(.timeLimit(.minutes(1)))
  func runningAppShowsTheTimeOfDayOfTheDevice() async throws {
    let controller = try await runningClockController()
    controller.settings = ClockSettings(format: .hours)
    defer { controller.settings = ClockSettings() }
    controller.view.layoutIfNeeded()
    let reading = try readingView(in: controller.view)

    var shown = ""
    var expected = ""
    repeat {
      shown = try await nextReading(of: reading, differentFrom: shown)
      expected = Date().formatted(
        Date.VerbatimFormatStyle(
          format:
            "\(hour: .twoDigits(clock: .twentyFourHour, hourCycle: .zeroBased)):\(minute: .twoDigits)",
          timeZone: .current, calendar: Calendar(identifier: .gregorian)))
    } while shown.prefix(5) != expected

    #expect(shown.prefix(5) == expected)
  }

  @Test(
    .timeLimit(.minutes(1)),
    arguments: [(ClockSettings.Appearance.dark, true), (.light, false)])
  func runningAppDrawsTheDigitsInsideAColouredBandInTheChosenAppearance(
    appearance: ClockSettings.Appearance, isDark: Bool
  ) async throws {
    let controller = try await runningClockController()
    let screen: UIView = controller.view
    controller.settings.appearance = appearance
    defer { controller.settings = ClockSettings() }
    try #require(screen.window).updateTraitsIfNeeded()
    screen.layoutIfNeeded()
    let band = try bandView(in: screen)
    _ = try await nextReading(of: try readingView(in: screen), differentFrom: "")

    let snapshot = try Snapshot(of: screen)

    let bandEdge = snapshot.pixel(x: Int(band.frame.minX) + 2, y: Int(band.frame.midY))
    let besideTheBand = snapshot.pixel(x: Int(band.innerFrame.minX) + 2, y: Int(band.frame.midY))
    #expect(bandEdge.isBlue || bandEdge.isOrange)
    #expect(isDark ? besideTheBand.isBlack : besideTheBand.isWhite)
    #expect(snapshot.hasPixel { isDark ? $0.isWhite : $0.isBlack })
  }

  @Test(
    .timeLimit(.minutes(1)),
    arguments: [
      (ClockSettings.Appearance.dark, UIUserInterfaceStyle.dark), (.light, .light),
      (.system, .unspecified),
    ])
  func runningAppAppliesTheChosenAppearanceToItsWholeWindow(
    appearance: ClockSettings.Appearance, style: UIUserInterfaceStyle
  ) async throws {
    let controller = try await runningClockController()
    #expect(controller.view.window?.overrideUserInterfaceStyle == .dark)

    controller.settings.appearance = appearance
    defer { controller.settings = ClockSettings() }

    #expect(controller.view.window?.overrideUserInterfaceStyle == style)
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

  @Test(.timeLimit(.minutes(1)), arguments: ClockSettings.QRCodePosition.allCases)
  func runningAppShowsACodeOfTheSecondTheDigitsShow(position: ClockSettings.QRCodePosition)
    async throws
  {
    let controller = try await runningClockController()
    controller.settings = ClockSettings(face: .digitsAndQRCode, qrCodePosition: position)
    defer { controller.settings = ClockSettings() }
    controller.view.layoutIfNeeded()
    let reading = try readingView(in: controller.view)
    _ = try await nextReading(of: reading, differentFrom: "")

    // Nothing else runs between these two lines, so both see the same frame.
    let messages = try Snapshot(of: controller.view).qrCodeMessages()
    let digits = reading.text

    let message = try #require(messages.first)
    #expect(messages.count == 1)
    #expect(message.wholeMatch(of: /\d{10}/) != nil)
    #expect(message.suffix(3) == digits.prefix(3))
  }

  @Test(
    .timeLimit(.minutes(1)),
    arguments: ClockSettings.Face.allCases, ClockSettings.QRCodePosition.allCases)
  func runningAppShowsThePartsOfTheChosenFace(
    face: ClockSettings.Face, position: ClockSettings.QRCodePosition
  ) async throws {
    let controller = try await runningClockController()
    let screen: UIView = controller.view
    let settings = ClockSettings(face: face, qrCodePosition: position)
    controller.settings = settings
    defer { controller.settings = ClockSettings() }
    screen.layoutIfNeeded()

    let layout = try expectedLayout(in: screen, settings: settings)
    let reading = try readingView(in: screen)
    let code = try #require(screen.subviews.compactMap { $0 as? QRCodeView }.first)
    #expect(reading.isHidden == (layout.reading == nil))
    #expect(code.isHidden == (layout.qrCode == nil))
    #expect(reading.isHidden || reading.frame == layout.reading)
    #expect(code.isHidden || code.frame == layout.qrCode)
    #expect(!(reading.isHidden && code.isHidden))
    if face == .digitsAndQRCode {
      // The frame of the code includes its clear space, which begins where the digits end.
      let isBesideOrBelow =
        position == .right
        ? code.frame.minX >= reading.frame.maxX : code.frame.minY >= reading.frame.maxY
      #expect(isBesideOrBelow)
    }
  }

  @Test(
    .timeLimit(.minutes(1)),
    arguments: [
      ClockSettings(face: .digits, showsDate: true, dateSize: .small),
      ClockSettings(face: .digits, showsDate: true, dateSize: .medium),
      ClockSettings(face: .digits, showsDate: true, dateSize: .large),
      ClockSettings(face: .digitsAndQRCode, showsDate: true),
      ClockSettings(face: .digitsAndQRCode, qrCodePosition: .right, showsDate: true),
      ClockSettings(face: .qrCode, showsDate: true, appearance: .light),
    ])
  func runningAppShowsTheDateAndTimeAboveTheFaceWhenAsked(settings: ClockSettings) async throws {
    let controller = try await runningClockController()
    let screen: UIView = controller.view
    let label = try #require(screen.subviews.compactMap { $0 as? UILabel }.first)
    #expect(label.isHidden)

    controller.settings = settings
    defer { controller.settings = ClockSettings() }
    try #require(screen.window).updateTraitsIfNeeded()
    screen.layoutIfNeeded()

    _ = try await nextReading(of: try readingView(in: screen), differentFrom: "")
    let shown = try #require(label.text)
    let recognized = try Snapshot(of: screen).recognizedText()
    // The clock shows the time at which its picture reaches the screen, a moment from now, so
    // around the end of a minute the label may be on either side of it.
    let aroundNow = [-1.0, 1.0].map {
      ClockReading.dateAndTime(
        unixTime: Date().timeIntervalSince1970 + $0, timeZone: .current, locale: .current)
    }

    #expect(!label.isHidden)
    #expect(label.frame == (try expectedLayout(in: screen, settings: settings).date))
    #expect(aroundNow.contains(shown))
    // Recognised in full, so the label has not cut the text short.
    #expect(recognized.joined().filter(\.isNumber).contains(shown.filter(\.isNumber)))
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
  func tappingTheScreenRevealsTheControlsWhichHideThemselvesAgain() async throws {
    let controller = try await runningClockController()
    let controls = [
      try control("Settings", in: controller.view),
      try control("About this clock", in: controller.view),
    ]

    controller.touchesEnded([], with: nil)

    #expect(controls.allSatisfy { $0.alpha == 1 })
    while controls.contains(where: { $0.alpha > 0 }) {
      try await Task.sleep(for: .milliseconds(50))
    }
  }

  @Test(.timeLimit(.minutes(1)))
  func runningAppKeepsTheControlsSideBySideInsideTheBandAndTheSafeArea() async throws {
    let screen = try await runningClockScreen()
    let settings = try control("Settings", in: screen)
    let info = try control("About this clock", in: screen)

    #expect(try content(of: screen).contains(settings.frame.union(info.frame)))
    #expect(settings.frame.maxX == info.frame.minX)
    #expect(settings.frame.minY == info.frame.minY)
    #expect(min(settings.frame.width, settings.frame.height, info.frame.width) >= 44)
  }

  @Test(.timeLimit(.minutes(1)))
  func theSettingsButtonOpensTheSettingsOfTheClock() async throws {
    let controller = try await runningClockController()
    controller.settings = ClockSettings(face: .digitsAndQRCode, format: .minutes)
    defer { controller.settings = ClockSettings() }
    controller.touchesEnded([], with: nil)

    try control("Settings", in: controller.view).sendActions(for: .primaryActionTriggered)
    while controller.presentedViewController == nil {
      try await Task.sleep(for: .milliseconds(10))
    }

    let navigation = try #require(controller.presentedViewController as? UINavigationController)
    let panel = try #require(navigation.topViewController as? SettingsViewController)
    #expect(panel.settings == controller.settings)
    await withCheckedContinuation { continuation in
      controller.dismiss(animated: false) { continuation.resume() }
    }
  }

  @Test
  func aChoiceInTheSettingsPanelChangesTheClockAtOnceAndIsKept() throws {
    let defaults = StorageSpy()
    let controller = detachedClock(defaults: defaults)
    controller.view.frame = CGRect(x: 0, y: 0, width: 1180, height: 820)
    controller.view.layoutIfNeeded()

    controller.makeSettingsPanel().change(\.face, to: .qrCode)

    #expect(controller.settings == ClockSettings(face: .qrCode))
    controller.view.layoutIfNeeded()
    #expect(try readingView(in: controller.view).isHidden)
    #expect(ClockSettings(storedIn: defaults) == ClockSettings(face: .qrCode))
  }

  @Test
  func keepsTheSettingsForTheNextLaunch() {
    let defaults = StorageSpy()
    let settings = ClockSettings(face: .digitsAndQRCode, showsDate: true)
    #expect(detachedClock(defaults: defaults).settings == ClockSettings())

    detachedClock(defaults: defaults).settings = settings

    #expect(detachedClock(defaults: defaults).settings == settings)
  }

  @Test(.timeLimit(.minutes(1)))
  func theInfoButtonOpensTheInfoPanel() async throws {
    let controller = try await runningClockController()
    controller.touchesEnded([], with: nil)

    try control("About this clock", in: controller.view)
      .sendActions(for: .primaryActionTriggered)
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
    let controller = detachedClock(defaults: StorageSpy())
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

  /// A clock outside any window, with stores of its own, so that it neither sees nor changes
  /// the settings of the running app or of iCloud.
  private func detachedClock(defaults: StorageSpy) -> ClockViewController {
    ClockViewController(defaults: defaults, cloud: nil, notifications: NotificationCenter())
  }

  private func expectedReadingFrame(in screen: UIView) throws -> CGRect {
    try #require(try expectedLayout(in: screen, settings: ClockSettings()).reading)
  }

  private func expectedLayout(in screen: UIView, settings: ClockSettings) throws -> ClockLayout {
    ClockLayout(
      content: try content(of: screen), settings: settings,
      readingAspectRatio: ReadingView.aspectRatio(of: ClockReading.sample(of: settings.format)),
      qrCodeClearSpace: QRCodeView.clearSpace)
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
        // A test run that was cut short may have left its settings stored on the simulator.
        if controller.settings != ClockSettings() {
          controller.settings = ClockSettings()
        }
        // The test before this one may have changed the settings back without a layout since.
        controller.view.window?.updateTraitsIfNeeded()
        controller.view.layoutIfNeeded()
        return controller
      }
      try await Task.sleep(for: .milliseconds(10))
    }
  }

  private func control(_ label: String, in screen: UIView) throws -> UIButton {
    try #require(
      screen.subviews.compactMap { $0 as? UIButton }.first { $0.accessibilityLabel == label })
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
