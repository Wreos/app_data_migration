package dev.fluttermigration.app_data_migration

import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodChannel

class AppDataMigrationPlugin : FlutterPlugin {
    private lateinit var channel: MethodChannel

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        val filesDirectory = binding.applicationContext.filesDir
        channel = MethodChannel(binding.binaryMessenger, "app_data_migration")
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "getAndroidFilesDirectory" -> result.success(filesDirectory.absolutePath)
                else -> result.notImplemented()
            }
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
    }
}
