import AudioToolbox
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

    // The new-order sound. The app repeats it until the order is answered.
    FlutterMethodChannel(
      name: "com.example.directbite_owner/order_alert",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    ).setMethodCallHandler { call, result in
      switch call.method {
      case "start":
        AudioServicesPlayAlertSound(SystemSoundID(1005))
        result(nil)
      case "stop":
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }
}
