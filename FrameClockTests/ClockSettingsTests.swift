import Foundation
import Testing

@testable import FrameClock

@MainActor
struct ClockSettingsTests {
  @Test
  func startsWithTheDigitsAloneInTheDarkAppearanceWhenNothingIsStored() throws {
    try withScratchDefaults { defaults in
      #expect(
        ClockSettings(storedIn: defaults)
          == ClockSettings(face: .digits, showsDate: false, appearance: .dark))
    }
  }

  @Test(arguments: ClockSettings.Face.allCases, ClockSettings.Appearance.allCases)
  func readsBackWhatItStored(face: ClockSettings.Face, appearance: ClockSettings.Appearance) throws
  {
    let settings = ClockSettings(face: face, showsDate: face != .digits, appearance: appearance)

    try withScratchDefaults { defaults in
      settings.store(in: defaults)

      #expect(ClockSettings(storedIn: defaults) == settings)
    }
  }

  // A later version of the app may store a choice that this one has never heard of.
  @Test(arguments: [
    ("face", ClockSettings(face: .digits, showsDate: true, appearance: .light)),
    ("appearance", ClockSettings(face: .qrCode, showsDate: true, appearance: .dark)),
  ])
  func fallsBackToTheDefaultWhereTheStoredChoiceIsUnknown(key: String, expected: ClockSettings)
    throws
  {
    try withScratchDefaults { defaults in
      ClockSettings(face: .qrCode, showsDate: true, appearance: .light).store(in: defaults)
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
