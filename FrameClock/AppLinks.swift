import Foundation

/// Pages published from this repository's `docs` folder.
enum AppLinks {
  private static let site = "https://joobypm.github.io/frame-clock/"

  static let privacyPolicy = page("privacy.html")
  static let support = page("")

  private static func page(_ path: String) -> URL {
    guard let url = URL(string: site + path) else {
      preconditionFailure("\(site + path) is not a valid URL")
    }
    return url
  }
}
