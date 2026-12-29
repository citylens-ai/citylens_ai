package com.citylensai.app

import android.os.Build
import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Android keeps a picture of the last screen for the list of recent apps, and
 * shows it for a moment when the user returns, before the app can draw. After
 * an automatic sign-out (FR-65) that picture would show private data, so it is
 * turned off. Normal screenshots still work.
 */
class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            setRecentsScreenshotEnabled(false)
        }
    }

    /**
     * The folder for reports that were not sent yet (unsent_report_store.dart).
     * Only this app can read it, and Android never backs it up.
     */
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.citylensai.app/private_storage",
        ).setMethodCallHandler { call, result ->
            if (call.method == "noBackupFolder") {
                result.success(noBackupFilesDir.path)
            } else {
                result.notImplemented()
            }
        }
    }

    // Before Android 13 only a "secure" window has no picture. The flag also
    // blocks normal screenshots, so it is on only while the app is leaving.
    override fun onPause() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        }
        super.onPause()
    }

    override fun onResume() {
        super.onResume()
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
        }
    }
}
