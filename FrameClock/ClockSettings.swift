import Foundation

/// What the user has chosen to see on the clock.
struct ClockSettings: Equatable {
  /// The raw values are what is stored, so they must stay the same from version to version.
  enum Face: String, CaseIterable {
    case digits
    case digitsAndQRCode
    case qrCode
  }

  private static let faceKey = "face"
  private static let showsDateKey = "showsDate"

  var face = Face.digits
  var showsDate = false
}

extension ClockSettings {
  /// Anything that was never stored, or that this version cannot make sense of, takes its
  /// default.
  init(storedIn defaults: UserDefaults) {
    self.init(
      face: defaults.string(forKey: Self.faceKey).flatMap(Face.init) ?? .digits,
      showsDate: defaults.bool(forKey: Self.showsDateKey))
  }

  func store(in defaults: UserDefaults) {
    defaults.set(face.rawValue, forKey: Self.faceKey)
    defaults.set(showsDate, forKey: Self.showsDateKey)
  }
}
