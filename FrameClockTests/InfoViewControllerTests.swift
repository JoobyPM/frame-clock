import Foundation
import Testing
import UIKit

@testable import FrameClock

@MainActor
struct InfoViewControllerTests {
  @Test
  func linksToThePrivacyPolicyAndTheSupportPage() throws {
    let text = try infoText()

    var links: [URL] = []
    text.enumerateAttribute(.link, in: NSRange(location: 0, length: text.length)) { value, _, _ in
      if let url = value as? URL {
        links.append(url)
      }
    }
    #expect(links == [AppLinks.privacyPolicy, AppLinks.support])
  }

  @Test
  func explainsTheReadingAndStatesThatNoDataIsCollected() throws {
    let text = try infoText().string

    let phrases = [
      "The digits", "The band", "The QR code", "The date and the time", "Appearance",
      "collects no data", "iCloud",
    ]
    for phrase in phrases {
      #expect(text.contains(phrase), "\(phrase)")
    }
  }

  // The simulator shares the Mac's file system, so the test can see the pages the repo publishes.
  @Test(arguments: [
    (AppLinks.privacyPolicy, "privacy.html", "privacy.html"),
    (AppLinks.support, "", "index.html"),
  ])
  func linksPointAtPagesThisRepositoryPublishes(link: URL, sitePath: String, file: String) {
    let repository = URL(filePath: #filePath).deletingLastPathComponent()
      .deletingLastPathComponent()
    let published = repository.appending(path: "docs").appending(path: file)

    #expect(link.absoluteString == "https://joobypm.github.io/frame-clock/" + sitePath)
    #expect(FileManager.default.fileExists(atPath: published.path()))
  }

  private func infoText() throws -> NSAttributedString {
    let controller = InfoViewController()
    controller.loadViewIfNeeded()
    return try #require(controller.view as? UITextView).attributedText
  }
}
