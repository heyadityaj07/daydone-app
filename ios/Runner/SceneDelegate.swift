import Flutter
import UIKit

@available(iOS 13.0, *)
class SceneDelegate: UIResponder, UIWindowSceneDelegate {
  var window: UIWindow?

  func scene(
    _ scene: UIScene,
    willConnectTo session: UISceneSession,
    options connectionOptions: UIScene.ConnectionOptions
  ) {
    guard let windowScene = scene as? UIWindowScene else { return }

    window = UIWindow(windowScene: windowScene)
    
    // 1. Get the shared engine from AppDelegate
    guard let appDelegate = UIApplication.shared.delegate as? AppDelegate,
          let engine = appDelegate.sharedEngine else {
      return
    }
    
    // 2. Set up the FlutterViewController with the shared engine
    let flutterViewController = FlutterViewController(engine: engine, nibName: nil, bundle: nil)
    window?.rootViewController = flutterViewController
    window?.makeKeyAndVisible()
    
    // 3. Register custom channels on this engine's messenger
    appDelegate.registerBadgeChannel(messenger: flutterViewController.binaryMessenger)
  }
}
