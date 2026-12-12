import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The app languages (FR-2). Hebrew first: it is the default.
const List<String> appLanguageCodes = ['he', 'ar', 'en'];

/// The current app language. MaterialApp listens to it, so changing the value
/// rebuilds the whole app in the new language at once (no restart).
///
/// Hebrew is the default on first launch: MaterialApp always gets this locale
/// explicitly, so the device language never overrides it.
final ValueNotifier<Locale> appLocale = ValueNotifier(const Locale('he'));

/// Key of the saved language on the device (shared_preferences).
const String _languageKey = 'language';

/// Switches the app language and saves it on the device (FR-2, US-10).
/// [languageCode] is 'he', 'ar' or 'en'. Hebrew and Arabic are
/// right-to-left, English is left-to-right.
///
/// The copy in the user's account (`users/{uid}.language`) is written by
/// CityLensApp, which listens to [appLocale].
void setAppLanguage(String languageCode) {
  if (!appLanguageCodes.contains(languageCode)) return;
  appLocale.value = Locale(languageCode);
  _saveOnDevice(languageCode);
}

/// Loads the language saved on this device, before the first frame.
/// Call it in main() before runApp. Without a saved value it stays Hebrew.
Future<void> loadSavedLanguage() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final code = prefs.getString(_languageKey);
    if (code != null && appLanguageCodes.contains(code)) {
      appLocale.value = Locale(code);
    }
  } catch (e) {
    // Not fatal: the app opens in Hebrew.
    debugPrint('Could not load the saved language: $e');
  }
}

/// shared_preferences stores small values on the device, so the language
/// survives a restart even before sign-in. A failure only costs the saved
/// choice, so it is logged and not shown to the user.
Future<void> _saveOnDevice(String languageCode) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_languageKey, languageCode);
  } catch (e) {
    debugPrint('Could not save the language: $e');
  }
}
