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
    launch(face: "digits", showsDate: false)

    waitForTheControlsToFade()
    capture("1-clock")
  }

  func testQRCode() {
    launch(face: "digitsAndQRCode", showsDate: true)

    waitForTheControlsToFade()
    capture("2-qr-code")
  }

  func testSettings() {
    launch(face: "digitsAndQRCode", showsDate: true)

    app.buttons["Settings"].tap()

    XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 10))
    XCTAssertTrue(app.staticTexts["Digits and QR Code"].exists)
    XCTAssertTrue(app.switches["Date"].exists)
    waitForTheControlsToFade()
    capture("3-settings")
  }

  func testInfoPanel() {
    launch(face: "digits", showsDate: false)

    infoButton.tap()

    XCTAssertTrue(app.navigationBars["Frame Clock"].waitForExistence(timeout: 10))
    XCTAssertTrue(app.links["Privacy Policy"].exists)
    XCTAssertTrue(app.links["Help and Support"].exists)
    capture("4-info")
  }

  /// Launch arguments of this form override the stored settings, so every picture shows the
  /// same thing whatever was last chosen on the simulator.
  private func launch(face: String, showsDate: Bool) {
    app.launchArguments = ["-face", face, "-showsDate", showsDate ? "YES" : "NO"]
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
