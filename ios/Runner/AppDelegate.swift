import Flutter
import UIKit
import UserNotifications
import FirebaseCore
import FirebaseAppCheck

@main
@objc class AppDelegate: FlutterAppDelegate {
  var sharedEngine: FlutterEngine?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Set App Check provider BEFORE GeneratedPluginRegistrant
    AppCheck.setAppCheckProviderFactory(MyAppCheckProviderFactory())

    // Create and run a single shared FlutterEngine
    let engine = FlutterEngine(name: "daydone_shared_engine")
    engine.run()
    
    // Register plugins with this specific engine
    GeneratedPluginRegistrant.register(with: engine)
    self.sharedEngine = engine

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  // Called by SceneDelegate after the Flutter engine is ready.
  // We register the badge channel here via the engine's binary messenger.
  func registerBadgeChannel(messenger: FlutterBinaryMessenger) {
    let badgeChannel = FlutterMethodChannel(
      name: "com.daydoneapp.mobile/badge",
      binaryMessenger: messenger
    )
    badgeChannel.setMethodCallHandler { (call: FlutterMethodCall, result: @escaping FlutterResult) in
      if call.method == "resetBadgeCount" {
        if #available(iOS 16.0, *) {
          UNUserNotificationCenter.current().setBadgeCount(0) { error in
            if let error = error {
              result(FlutterError(
                code: "UNAUTHORIZED",
                message: "Error setting badge count: \(error.localizedDescription)",
                details: nil
              ))
            } else {
              result(nil)
            }
          }
        } else {
          UIApplication.shared.applicationIconBadgeNumber = 0
          result(nil)
        }
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
  }
}

// MARK: - App Check Provider Factory
class MyAppCheckProviderFactory: NSObject, AppCheckProviderFactory {
  func createProvider(with app: FirebaseApp) -> AppCheckProvider? {
    #if DEBUG
    return AppCheckDebugProvider(app: app)
    #else
    return AppAttestProvider(app: app)
    #endif
  }
}
