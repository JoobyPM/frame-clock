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
    let window = UIWindow(windowScene: windowScene)
    window.rootViewController = ClockViewController()
    window.makeKeyAndVisible()
    self.window = window
  }
}
