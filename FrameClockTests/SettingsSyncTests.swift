import Foundation
import Testing
import UIKit

@testable import FrameClock

/// How the clock keeps its settings the same as on the user's other devices. The stores and the
/// notification centre are stand-ins, so the tests neither need nor touch an iCloud account.
@MainActor
struct SettingsSyncTests {
  nonisolated private static let own = ClockSettings(face: .digitsAndQRCode, format: .minutes)
  nonisolated private static let others = ClockSettings(
    face: .qrCode, format: .hours, qrCodePosition: .right, showsDate: true, dateSize: .large,
    appearance: .light)

  private let defaults = StorageSpy(holding: own)
  private let notifications = NotificationCenter()

  @Test
  func startsWithTheSettingsThatICloudHolds() {
    let cloud = StorageSpy(holding: Self.others)

    let controller = clock(cloud: cloud)

    #expect(controller.settings == Self.others)
    #expect(ClockSettings(storedIn: defaults) == Self.others)
    #expect(cloud.synchronizations == 1)
  }

  // An empty store may only mean that iCloud has not delivered yet. Filling it with this
  // device's settings could then replace newer ones from another device.
  @Test
  func keepsItsOwnSettingsWhileICloudHoldsNoneAndDoesNotSendThem() {
    let cloud = StorageSpy()

    let controller = clock(cloud: cloud)

    #expect(controller.settings == Self.own)
    #expect(cloud.writes == 0)
  }

  // An earlier version of the app on another device knows fewer settings than this one.
  @Test(arguments: [
    (["face": "qrCode"] as [String: any Sendable], ClockSettings(face: .qrCode, format: .minutes)),
    (
      ["showsDate": true, "appearance": "light"],
      ClockSettings(face: .digitsAndQRCode, format: .minutes, showsDate: true, appearance: .light)
    ),
    (
      ["face": "hologram", "format": "hh:mm:ss"],
      ClockSettings(face: .digitsAndQRCode, format: .hours)
    ),
  ])
  func takesFromICloudOnlyWhatItHoldsAndUnderstands(
    held: [String: any Sendable], expected: ClockSettings
  ) {
    let controller = clock(cloud: StorageSpy(held as [String: Any]))

    #expect(controller.settings == expected)
  }

  @Test
  func sendsAChoiceMadeOnThisDeviceToICloud() {
    let cloud = StorageSpy()
    let controller = clock(cloud: cloud)

    controller.makeSettingsPanel().change(\.format, to: .hoursAndTenths)

    let expected = ClockSettings(face: .digitsAndQRCode, format: .hoursAndTenths)
    #expect(controller.settings == expected)
    #expect(ClockSettings(storedIn: cloud) == expected)
    #expect(ClockSettings(storedIn: defaults) == expected)
  }

  @Test(.timeLimit(.minutes(1)))
  func adoptsAChangeThatArrivesFromAnotherDeviceWithoutSendingItBack() async throws {
    let cloud = StorageSpy()
    let controller = clock(cloud: cloud)
    let panel = controller.makeSettingsPanel()
    panel.loadViewIfNeeded()

    cloud.receive(Self.others)
    notifications.post(
      name: NSUbiquitousKeyValueStore.didChangeExternallyNotification, object: cloud,
      userInfo: [NSUbiquitousKeyValueStoreChangeReasonKey: NSUbiquitousKeyValueStoreServerChange])
    while controller.settings != Self.others {
      try await Task.sleep(for: .milliseconds(1))
    }

    #expect(ClockSettings(storedIn: defaults) == Self.others)
    #expect(panel.settings == Self.others)
    #expect(cloud.writes == 0)
  }

  @Test(.timeLimit(.minutes(1)))
  func catchesUpWithICloudWhenTheAppReturnsToTheForeground() async throws {
    let cloud = StorageSpy()
    let controller = clock(cloud: cloud)
    cloud.receive(Self.others)

    notifications.post(name: UIApplication.willEnterForegroundNotification, object: nil)
    while controller.settings != Self.others {
      try await Task.sleep(for: .milliseconds(1))
    }

    #expect(cloud.synchronizations == 2)
    #expect(cloud.writes == 0)
  }

  @Test(.timeLimit(.minutes(1)))
  func ignoresChangesInAnotherStore() async throws {
    let cloud = StorageSpy()
    let controller = clock(cloud: cloud)
    cloud.receive(Self.others)

    notifications.post(
      name: NSUbiquitousKeyValueStore.didChangeExternallyNotification, object: StorageSpy())
    try await Task.sleep(for: .milliseconds(50))

    #expect(controller.settings == Self.own)
  }

  @Test
  func keepsTheSettingsOnThisDeviceAloneWithoutICloud() {
    let controller = ClockViewController(
      defaults: defaults, cloud: nil, notifications: notifications)

    controller.makeSettingsPanel().change(\.format, to: .hours)
    notifications.post(name: UIApplication.willEnterForegroundNotification, object: nil)

    let expected = ClockSettings(face: .digitsAndQRCode, format: .hours)
    #expect(controller.settings == expected)
    #expect(ClockSettings(storedIn: defaults) == expected)
  }

  private func clock(cloud: StorageSpy) -> ClockViewController {
    ClockViewController(defaults: defaults, cloud: cloud, notifications: notifications)
  }
}
