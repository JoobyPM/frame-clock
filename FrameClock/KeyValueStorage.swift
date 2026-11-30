import Foundation

/// A store of values by name. The settings are kept in two of them: the device's own, and the
/// one that iCloud copies to the user's other devices.
protocol KeyValueStorage: AnyObject {
  func object(forKey key: String) -> Any?
  func string(forKey key: String) -> String?
  func bool(forKey key: String) -> Bool
  func set(_ value: Any?, forKey key: String)

  /// Asks the store to catch up with wherever else its values are kept.
  @discardableResult func synchronize() -> Bool
}

extension UserDefaults: KeyValueStorage {}

extension NSUbiquitousKeyValueStore: KeyValueStorage {}
