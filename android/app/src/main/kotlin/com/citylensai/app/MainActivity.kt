package com.citylensai.app

import android.app.UiModeManager
import android.content.Context
import android.graphics.drawable.ColorDrawable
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
 *
 * It also gives the start screen the appearance chosen in the app (FR-66),
 * which may differ from the phone's own setting.
 */
class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            setRecentsScreenshotEnabled(false)
        }
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) showSavedBackground()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger

        // Called from lib/features/appearance/appearance_controller.dart.
        MethodChannel(messenger, "citylens/appearance")
            .setMethodCallHandler { call, result ->
                if (call.method == "setNightMode") {
                    setNightMode(call.arguments as? String)
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }

        // The folder for reports that were not sent yet
        // (unsent_report_store.dart). Only this app can read it, and Android
        // never backs it up.
        MethodChannel(messenger, "com.citylensai.app/private_storage")
            .setMethodCallHandler { call, result ->
                if (call.method == "noBackupFolder") {
                    result.success(noBackupFilesDir.path)
                } else {
                    result.notImplemented()
                }
            }

        // The screen stays on during a drive (screen_awake.dart).
        MethodChannel(messenger, "com.citylensai.app/screen")
            .setMethodCallHandler { call, result ->
                if (call.method == "keepOn") {
                    val flag = WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
                    if (call.arguments == true) {
                        window.addFlags(flag)
                    } else {
                        window.clearFlags(flag)
                    }
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
    }

    // Android 12 and later remember this for the app and use it for the start
    // screen, before any of our code runs. AUTO: follow the phone.
    private fun setNightMode(choice: String?) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return
        getSystemService(UiModeManager::class.java).setApplicationNightMode(
            when (choice) {
                "light" -> UiModeManager.MODE_NIGHT_NO
                "dark" -> UiModeManager.MODE_NIGHT_YES
                else -> UiModeManager.MODE_NIGHT_AUTO
            },
        )
    }

    // Before Android 12 the start screen itself follows the phone. The empty
    // window after it, until Flutter draws, gets the chosen color here: same
    // colors as in res/values/colors.xml and res/values-night/colors.xml.
    private fun showSavedBackground() {
        val choice = getSharedPreferences(
            "FlutterSharedPreferences",
            Context.MODE_PRIVATE,
        ).getString("flutter.appearance", null)
        val color = when (choice) {
            "light" -> 0xFFFFF2F3.toInt()
            "dark" -> 0xFF133533.toInt()
            else -> return
        }
        window.setBackgroundDrawable(ColorDrawable(color))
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
