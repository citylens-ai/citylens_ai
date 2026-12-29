import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The user's choice: light, dark, or follow the phone (FR-66).
///
/// [ThemeMode] is Flutter's own type for exactly these three values.
/// MaterialApp listens to this notifier, so a change recolors the open screen
/// at once and nothing the user typed is lost.
final ValueNotifier<ThemeMode> appAppearance = ValueNotifier(ThemeMode.system);

/// Key of the saved choice on the device. Android reads it too, before
/// Flutter starts (MainActivity.kt): change both together.
const String appearanceKey = 'appearance';

/// Tells Android about the choice, for the start screen.
const MethodChannel appearanceChannel = MethodChannel('citylens/appearance');

/// Changes the appearance and saves it on this device. It is not part of the
/// account: the same user may want dark on one phone and light on another.
Future<void> setAppearance(ThemeMode mode) async {
  appAppearance.value = mode;
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(appearanceKey, mode.name);
  } catch (e) {
    // Only costs the saved choice, so it is logged and not shown.
    debugPrint('Could not save the appearance: $e');
  }
  await _tellAndroid(mode);
}

/// Loads the saved choice. Call it in main() before runApp, so the first
/// frame already has the right colors. Without one, the app follows the phone.
Future<void> loadSavedAppearance() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(appearanceKey);
    appAppearance.value =
        ThemeMode.values.asNameMap()[saved] ?? ThemeMode.system;
  } catch (e) {
    debugPrint('Could not load the appearance: $e');
  }
}

/// Android draws the start screen before Flutter runs, so it must know the
/// choice by itself. Other platforms have no such setting.
Future<void> _tellAndroid(ThemeMode mode) async {
  if (defaultTargetPlatform != TargetPlatform.android) return;
  try {
    await appearanceChannel.invokeMethod<void>('setNightMode', mode.name);
  } on PlatformException catch (e) {
    debugPrint('Could not set the start screen: $e');
  } on MissingPluginException {
    // Widget tests have no Android side.
  }
}
