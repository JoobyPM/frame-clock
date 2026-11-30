import Foundation
import Testing

@testable import FrameClock

/// Checks the App Store listing kept in `AppStore/metadata`. The simulator shares the Mac's file
/// system, so the tests can read the repository.
struct StoreListingTests {
  private static let listing = URL(filePath: #filePath).deletingLastPathComponent()
    .deletingLastPathComponent().appending(path: "AppStore/metadata/en-US")

  // App Store Connect refuses a field that is longer than its limit.
  @Test(arguments: [
    ("name.txt", 30),
    ("subtitle.txt", 30),
    ("keywords.txt", 100),
    ("promotional_text.txt", 170),
    ("description.txt", 4000),
  ])
  func fitsTheLengthLimitOfEachField(file: String, limit: Int) throws {
    let text = try field(file)

    #expect(!text.isEmpty)
    #expect(text.count <= limit)
  }

  @Test(arguments: [
    ("privacy_url.txt", AppLinks.privacyPolicy),
    ("support_url.txt", AppLinks.support),
    ("marketing_url.txt", AppLinks.support),
  ])
  func usesTheSameLinksAsTheApp(file: String, link: URL) throws {
    #expect(try field(file) == link.absoluteString)
  }

  private func field(_ file: String) throws -> String {
    try String(contentsOf: Self.listing.appending(path: file), encoding: .utf8)
      .trimmingCharacters(in: .whitespacesAndNewlines)
  }
}
