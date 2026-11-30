import Foundation
import Testing

/// Runs `body` with a settings store of its own, which is deleted afterwards, so that a test
/// neither sees nor leaves behind what the app or another test stored.
@MainActor
func withScratchDefaults<Result>(_ body: (UserDefaults) throws -> Result) throws -> Result {
  let suite = "scratch-\(UUID().uuidString)"
  let defaults = try #require(UserDefaults(suiteName: suite))
  defer { defaults.removePersistentDomain(forName: suite) }
  return try body(defaults)
}
