import UIKit

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
  var window: UIWindow?

  func scene(
    _ scene: UIScene, willConnectTo session: UISceneSession,
    options connectionOptions: UIScene.ConnectionOptions
  ) {
    guard let windowScene = scene as? UIWindowScene else {
      preconditionFailure("The app declares no scene role other than a window")
    }
    let defaults = UserDefaults.standard
    // Settings given as launch arguments mark a test or a demonstration. Such a run must
    // neither take its settings from the user's other devices nor change theirs.
    let isDemonstration = ClockSettings.areAmong(
      defaults.volatileDomain(forName: UserDefaults.argumentDomain))
    let window = UIWindow(windowScene: windowScene)
    window.rootViewController = ClockViewController(
      defaults: defaults, cloud: isDemonstration ? nil : NSUbiquitousKeyValueStore.default,
      notifications: .default)
    window.makeKeyAndVisible()
    self.window = window
  }
}
