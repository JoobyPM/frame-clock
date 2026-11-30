import Foundation

/// What the user has chosen to see on the clock.
///
/// The raw values of the choices are what is stored, so they must stay the same from version to
/// version.
struct ClockSettings: Equatable {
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

  var face = Face.digits
  var format = ClockReading.Format.unixSeconds
  var qrCodePosition = QRCodePosition.below
  /// Whether the date and the time of day stand above the clock.
  var showsDate = false
  var dateSize = DateSize.medium
  var appearance = Appearance.dark
}

extension ClockSettings {
  private enum Key {
    static let face = "face"
    static let format = "format"
    static let qrCodePosition = "qrCodePosition"
    static let showsDate = "showsDate"
    static let dateSize = "dateSize"
    static let appearance = "appearance"

    static let all = [face, format, qrCodePosition, showsDate, dateSize, appearance]
  }

  /// Whether any setting is among the given values by name, such as the app's launch arguments.
  static func areAmong(_ values: [String: Any]) -> Bool {
    Key.all.contains { values[$0] != nil }
  }

  /// - Parameter fallback: Takes the place of anything that was never stored, or that this
  ///   version cannot make sense of.
  init(storedIn storage: KeyValueStorage, default fallback: ClockSettings = ClockSettings()) {
    self.init(
      face: Self.choice(Key.face, in: storage) ?? fallback.face,
      format: Self.choice(Key.format, in: storage) ?? fallback.format,
      qrCodePosition: Self.choice(Key.qrCodePosition, in: storage) ?? fallback.qrCodePosition,
      showsDate: storage.object(forKey: Key.showsDate) == nil
        ? fallback.showsDate : storage.bool(forKey: Key.showsDate),
      dateSize: Self.choice(Key.dateSize, in: storage) ?? fallback.dateSize,
      appearance: Self.choice(Key.appearance, in: storage) ?? fallback.appearance)
  }

  func store(in storage: KeyValueStorage) {
    storage.set(face.rawValue, forKey: Key.face)
    storage.set(format.rawValue, forKey: Key.format)
    storage.set(qrCodePosition.rawValue, forKey: Key.qrCodePosition)
    storage.set(showsDate, forKey: Key.showsDate)
    storage.set(dateSize.rawValue, forKey: Key.dateSize)
    storage.set(appearance.rawValue, forKey: Key.appearance)
  }

  private static func choice<Choice: RawRepresentable<String>>(
    _ key: String, in storage: KeyValueStorage
  ) -> Choice? {
    storage.string(forKey: key).flatMap(Choice.init)
  }
}
