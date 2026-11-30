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
    app.launch()
  }

  override func tearDown() async throws {
    // Leave the simulator the way other test runs expect to find it.
    XCUIDevice.shared.orientation = .portrait
  }

  func testClock() {
    XCTAssertTrue(infoButton.waitForExistence(timeout: 10))
    // The store image should show what a recording shows: the clock and nothing else.
    XCTAssertTrue(infoButton.waitForNonExistence(timeout: 10))
    // The button stops existing when its fade-out starts, so let the fade finish.
    XCTAssertEqual(XCTWaiter.wait(for: [expectation(description: "fade")], timeout: 1), .timedOut)

    capture("1-clock")
  }

  func testInfoPanel() {
    XCTAssertTrue(infoButton.waitForExistence(timeout: 10))

    infoButton.tap()

    XCTAssertTrue(app.navigationBars["Frame Clock"].waitForExistence(timeout: 10))
    XCTAssertTrue(app.links["Privacy Policy"].exists)
    XCTAssertTrue(app.links["Help and Support"].exists)
    capture("2-info")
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
