import Foundation
import Testing

@testable import FrameClock

@MainActor
struct ClockSettingsTests {
  /// Settings in which every choice differs from its default.
  nonisolated private static let changed = ClockSettings(
    face: .qrCode, format: .hours, qrCodePosition: .right, showsDate: true, dateSize: .large,
    appearance: .light)

  @Test
  func startsWithTheDigitsAloneInTheDarkAppearanceWhenNothingIsStored() throws {
    try withScratchDefaults { defaults in
      #expect(
        ClockSettings(storedIn: defaults)
          == ClockSettings(
            face: .digits, format: .unixSeconds, qrCodePosition: .below, showsDate: false,
            dateSize: .medium, appearance: .dark))
    }
  }

  @Test(arguments: [
    ClockSettings(),
    changed,
    ClockSettings(face: .digitsAndQRCode, format: .seconds, showsDate: true, appearance: .system),
    ClockSettings(face: .digits, format: .minutes, qrCodePosition: .right),
    ClockSettings(face: .digits, format: .minutesAndTenths, showsDate: true, dateSize: .small),
    ClockSettings(face: .digits, format: .hoursAndTenths),
  ])
  func readsBackWhatItStored(settings: ClockSettings) throws {
    try withScratchDefaults { defaults in
      settings.store(in: defaults)

      #expect(ClockSettings(storedIn: defaults) == settings)
    }
  }

  // A later version of the app may store a choice that this one has never heard of.
  @Test(arguments: ["face", "format", "qrCodePosition", "dateSize", "appearance"])
  func fallsBackToTheDefaultWhereTheStoredChoiceIsUnknown(key: String) throws {
    var expected = Self.changed
    switch key {
    case "face": expected.face = ClockSettings().face
    case "format": expected.format = ClockSettings().format
    case "qrCodePosition": expected.qrCodePosition = ClockSettings().qrCodePosition
    case "dateSize": expected.dateSize = ClockSettings().dateSize
    default: expected.appearance = ClockSettings().appearance
    }

    try withScratchDefaults { defaults in
      Self.changed.store(in: defaults)
      defaults.set("hologram", forKey: key)

      #expect(ClockSettings(storedIn: defaults) == expected)
    }
  }

  // An earlier version of the app, or another device, may have stored fewer settings.
  @Test
  func takesWhatIsNotStoredFromTheGivenDefault() {
    let storage = StorageSpy(["format": "ss.s", "showsDate": false])

    let settings = ClockSettings(storedIn: storage, default: Self.changed)

    var expected = Self.changed
    expected.format = .seconds
    expected.showsDate = false
    #expect(settings == expected)
  }

  // `make screenshots` and the tests start the app with settings as launch arguments.
  @Test(arguments: [
    (["face": "qrCode"], true),
    (["showsDate": "YES", "NSDocumentRevisionsDebugMode": "YES"], true),
    (["AppleLanguages": "(en)"], false),
    ([:], false),
  ])
  func recognisesSettingsAmongLaunchArguments(arguments: [String: String], found: Bool) {
    #expect(ClockSettings.areAmong(arguments) == found)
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
