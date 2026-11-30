import Foundation
import Testing

@testable import FrameClock

@MainActor
struct ClockSettingsTests {
  /// Settings in which every choice differs from its default.
  nonisolated private static let changed = ClockSettings(
    face: .qrCode, format: .hours, showsDate: true, appearance: .light)

  @Test
  func startsWithTheDigitsAloneInTheDarkAppearanceWhenNothingIsStored() throws {
    try withScratchDefaults { defaults in
      #expect(
        ClockSettings(storedIn: defaults)
          == ClockSettings(
            face: .digits, format: .unixSeconds, showsDate: false, appearance: .dark))
    }
  }

  @Test(arguments: [
    ClockSettings(),
    changed,
    ClockSettings(face: .digitsAndQRCode, format: .seconds, showsDate: true, appearance: .system),
    ClockSettings(face: .digits, format: .minutes, showsDate: false, appearance: .light),
    ClockSettings(face: .digits, format: .minutesAndTenths, showsDate: true, appearance: .dark),
    ClockSettings(face: .digits, format: .hoursAndTenths, showsDate: false, appearance: .dark),
  ])
  func readsBackWhatItStored(settings: ClockSettings) throws {
    try withScratchDefaults { defaults in
      settings.store(in: defaults)

      #expect(ClockSettings(storedIn: defaults) == settings)
    }
  }

  // A later version of the app may store a choice that this one has never heard of.
  @Test(arguments: [
    ("face", ClockSettings(face: .digits, format: .hours, showsDate: true, appearance: .light)),
    (
      "format",
      ClockSettings(face: .qrCode, format: .unixSeconds, showsDate: true, appearance: .light)
    ),
    (
      "appearance", ClockSettings(face: .qrCode, format: .hours, showsDate: true, appearance: .dark)
    ),
  ])
  func fallsBackToTheDefaultWhereTheStoredChoiceIsUnknown(key: String, expected: ClockSettings)
    throws
  {
    try withScratchDefaults { defaults in
      Self.changed.store(in: defaults)
      defaults.set("hologram", forKey: key)

      #expect(ClockSettings(storedIn: defaults) == expected)
    }
  }

  // The App Store asks every app that keeps settings this way to say so in a privacy manifest.
  @Test
  func declaresItsUseOfTheSettingsStoreInThePrivacyManifest() throws {
    let url = try #require(Bundle.main.url(forResource: "PrivacyInfo", withExtension: "xcprivacy"))
    let manifest = try #require(NSDictionary(contentsOf: url) as? [String: Any])
    let accessed = try #require(manifest["NSPrivacyAccessedAPITypes"] as? [[String: Any]])

    #expect(accessed.count == 1)
    #expect(
      accessed.first?["NSPrivacyAccessedAPIType"] as? String
        == "NSPrivacyAccessedAPICategoryUserDefaults")
    #expect(accessed.first?["NSPrivacyAccessedAPITypeReasons"] as? [String] == ["CA92.1"])
    #expect(manifest["NSPrivacyTracking"] as? Bool == false)
    #expect((manifest["NSPrivacyCollectedDataTypes"] as? [Any])?.isEmpty == true)
  }
}
