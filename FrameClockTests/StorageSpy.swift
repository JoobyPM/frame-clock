import Foundation

@testable import FrameClock

/// A store in memory that counts how often it is written and asked to synchronize.
final class StorageSpy: KeyValueStorage {
  private(set) var values: [String: Any]
  private(set) var writes = 0
  private(set) var synchronizations = 0

  init(_ values: [String: Any] = [:]) {
    self.values = values
  }

  convenience init(holding settings: ClockSettings) {
    self.init()
    settings.store(in: self)
    writes = 0
  }

  func object(forKey key: String) -> Any? { values[key] }

  func string(forKey key: String) -> String? { values[key] as? String }

  func bool(forKey key: String) -> Bool { values[key] as? Bool ?? false }

  func set(_ value: Any?, forKey key: String) {
    values[key] = value
    writes += 1
  }

  /// Stands for a change made on another device, which is not a write by this one.
  func receive(_ settings: ClockSettings) {
    let writesSoFar = writes
    settings.store(in: self)
    writes = writesSoFar
  }

  func synchronize() -> Bool {
    synchronizations += 1
    return true
  }
}
