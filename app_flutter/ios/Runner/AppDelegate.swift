import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    // lib/core/platform/secure_screen.dart; SceneDelegate draws the cover.
    let secureScreen = FlutterMethodChannel(
      name: "photobooking/secure_screen",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    secureScreen.setMethodCallHandler { call, result in
      guard call.method == "setSecure" else {
        result(FlutterMethodNotImplemented)
        return
      }
      SceneDelegate.isSecure = call.arguments as? Bool ?? false
      result(nil)
    }
  }
}
