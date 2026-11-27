import Flutter
import Foundation

public final class AppDataMigrationPlugin: NSObject, FlutterPlugin {
    public static func register(with registrar: FlutterPluginRegistrar) {
        let channel = FlutterMethodChannel(
            name: "app_data_migration", binaryMessenger: registrar.messenger())
        registrar.addMethodCallDelegate(AppDataMigrationPlugin(), channel: channel)
    }

    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "getIosApplicationSupportDirectory":
            let directory = FileManager.default.urls(
                for: .applicationSupportDirectory, in: .userDomainMask
            ).first
            result(directory?.path)
        default:
            result(FlutterMethodNotImplemented)
        }
    }
}
