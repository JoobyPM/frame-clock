import XCTest

/// Captures the App Store screenshots from the running app. Run with `make screenshots`.
@MainActor
final class StoreScreenshots: XCTestCase {
  private let app = XCUIApplication()

  private var infoButton: XCUIElement { app.buttons["About this clock"] }

  override func setUp() async throws {
    continueAfterFailure = false
    // The clock is made to stand in a camera shot, which is nearly always landscape.
    XCUIDevice.shared.orientation = .landscapeLeft
  }

  override func tearDown() async throws {
    // Leave the simulator the way other test runs expect to find it.
    XCUIDevice.shared.orientation = .portrait
  }

  func testClock() {
    launch()

    waitForTheControlsToFade()
    capture("1-clock")
  }

  func testTimeAndQRCode() {
    launch(face: "digitsAndQRCode", format: "hh:mm:ss.s", showsDate: true)

    waitForTheControlsToFade()
    capture("2-time-and-qr-code")
  }

  func testLightAppearance() {
    launch(face: "digitsAndQRCode", format: "ss.s", qrCodePosition: "right", appearance: "light")

    waitForTheControlsToFade()
    capture("3-light")
  }

  func testSettings() {
    launch(face: "digitsAndQRCode", format: "hh:mm:ss.s", showsDate: true)

    app.buttons["Settings"].tap()

    XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 10))
    XCTAssertTrue(app.staticTexts["Show"].exists)
    XCTAssertTrue(app.staticTexts["Format"].exists)
    XCTAssertTrue(app.switches["Date and Time"].exists)
    waitForTheControlsToFade()
    capture("4-settings")
  }

  func testInfoPanel() {
    launch()

    infoButton.tap()

    XCTAssertTrue(app.navigationBars["Frame Clock"].waitForExistence(timeout: 10))
    XCTAssertTrue(app.links["Privacy Policy"].exists)
    XCTAssertTrue(app.links["Help and Support"].exists)
    capture("5-info")
  }

  /// Starts the app with its settings given as launch arguments, which take the place of the
  /// stored ones and keep the app from syncing with iCloud. Every setting is given, because one
  /// that is not would be whatever was last chosen on the simulator. The defaults here are
  /// those of the app.
  private func launch(
    face: String = "digits", format: String = "sss.s", qrCodePosition: String = "below",
    showsDate: Bool = false, dateSize: String = "medium", appearance: String = "dark"
  ) {
    app.launchArguments = [
      "-face", face, "-format", format, "-qrCodePosition", qrCodePosition,
      "-showsDate", showsDate ? "YES" : "NO", "-dateSize", dateSize, "-appearance", appearance,
    ]
    app.launch()
    XCTAssertTrue(infoButton.waitForExistence(timeout: 10))
  }

  /// The store image should show what a recording shows: the clock without its controls. They
  /// hide four seconds after the launch, whether or not a panel has been opened over them.
  private func waitForTheControlsToFade() {
    XCTAssertEqual(XCTWaiter.wait(for: [expectation(description: "fade")], timeout: 6), .timedOut)
  }

  /// The screenshot's pixels are always in the device's portrait and only its orientation flag
  /// says which way is up. Attached as it is, a landscape screen comes out sideways, so the
  /// picture is redrawn upright first.
  private func capture(_ name: String) {
    let screenshot = XCUIScreen.main.screenshot().image
    let format = UIGraphicsImageRendererFormat()
    format.scale = screenshot.scale
    // The App Store rejects images with transparency and has no use for wide colour.
    format.opaque = true
    format.preferredRange = .standard
    let upright = UIGraphicsImageRenderer(size: screenshot.size, format: format).image { _ in
      screenshot.draw(at: .zero)
    }

    let attachment = XCTAttachment(image: upright, quality: .original)
    attachment.name = name
    attachment.lifetime = .keepAlways
    add(attachment)
  }
}
