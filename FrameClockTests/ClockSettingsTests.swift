import Foundation
import Testing

@testable import FrameClock

@MainActor
struct ClockSettingsTests {
  @Test
  func startsWithTheDigitsAloneWhenNothingIsStored() throws {
    try withScratchDefaults { defaults in
      #expect(ClockSettings(storedIn: defaults) == ClockSettings(face: .digits, showsDate: false))
    }
  }

  @Test(arguments: ClockSettings.Face.allCases, [true, false])
  func readsBackWhatItStored(face: ClockSettings.Face, showsDate: Bool) throws {
    let settings = ClockSettings(face: face, showsDate: showsDate)

    try withScratchDefaults { defaults in
      settings.store(in: defaults)

      #expect(ClockSettings(storedIn: defaults) == settings)
    }
  }

  // A later version of the app may store a face that this one has never heard of.
  @Test
  func showsTheDigitsWhenTheStoredFaceIsUnknown() throws {
    try withScratchDefaults { defaults in
      ClockSettings(face: .qrCode, showsDate: true).store(in: defaults)
      defaults.set("hologram", forKey: "face")

      #expect(ClockSettings(storedIn: defaults) == ClockSettings(face: .digits, showsDate: true))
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
