import 'package:material_ui/material_ui.dart';

/// The current app language. MaterialApp listens to it, so changing the value
/// rebuilds the whole app in the new language at once (no restart).
///
/// TODO(US-10): Save the chosen language and load it on the next launch
/// (later with the shared_preferences package). Today it resets to Hebrew.
///
/// Hebrew is the default on first launch: MaterialApp always gets this locale
/// explicitly, so the device language never overrides it.
final ValueNotifier<Locale> appLocale = ValueNotifier(const Locale('he'));

/// Switches the app language. [languageCode] is 'he', 'ar' or 'en'.
/// Hebrew and Arabic are right-to-left, English is left-to-right.
void setAppLanguage(String languageCode) {
  appLocale.value = Locale(languageCode);
}
