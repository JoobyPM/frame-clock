import Foundation

/// What the user has chosen to see on the clock.
struct ClockSettings: Equatable {
  /// The raw values are what is stored, so they must stay the same from version to version.
  enum Face: String, CaseIterable {
    case digits
    case digitsAndQRCode
    case qrCode
  }

  /// Where the QR code stands when the digits are shown as well.
  enum QRCodePosition: String, CaseIterable {
    case below
    case right
  }

  enum DateSize: String, CaseIterable {
    case small
    case medium
    case large
  }

  enum Appearance: String, CaseIterable {
    case dark
    case light
    /// Whichever of the two the device is using.
    case system
  }

  private static let faceKey = "face"
  private static let formatKey = "format"
  private static let qrCodePositionKey = "qrCodePosition"
  private static let showsDateKey = "showsDate"
  private static let dateSizeKey = "dateSize"
  private static let appearanceKey = "appearance"

  var face = Face.digits
  var format = ClockReading.Format.unixSeconds
  var qrCodePosition = QRCodePosition.below
  /// Whether the date and the time of day stand above the clock.
  var showsDate = false
  var dateSize = DateSize.medium
  var appearance = Appearance.dark
}

extension ClockSettings {
  /// Anything that was never stored, or that this version cannot make sense of, takes its
  /// default.
  init(storedIn defaults: UserDefaults) {
    self.init(
      face: defaults.string(forKey: Self.faceKey).flatMap(Face.init) ?? .digits,
      format: defaults.string(forKey: Self.formatKey).flatMap(ClockReading.Format.init)
        ?? .unixSeconds,
      qrCodePosition: defaults.string(forKey: Self.qrCodePositionKey)
        .flatMap(QRCodePosition.init) ?? .below,
      showsDate: defaults.bool(forKey: Self.showsDateKey),
      dateSize: defaults.string(forKey: Self.dateSizeKey).flatMap(DateSize.init) ?? .medium,
      appearance: defaults.string(forKey: Self.appearanceKey).flatMap(Appearance.init) ?? .dark)
  }

  func store(in defaults: UserDefaults) {
    defaults.set(face.rawValue, forKey: Self.faceKey)
    defaults.set(format.rawValue, forKey: Self.formatKey)
    defaults.set(qrCodePosition.rawValue, forKey: Self.qrCodePositionKey)
    defaults.set(showsDate, forKey: Self.showsDateKey)
    defaults.set(dateSize.rawValue, forKey: Self.dateSizeKey)
    defaults.set(appearance.rawValue, forKey: Self.appearanceKey)
  }
}
