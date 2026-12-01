import 'package:material_ui/material_ui.dart';

/// The current app language. MaterialApp listens to it, so changing the value
/// rebuilds the whole app in the new language at once (no restart).
///
/// TODO(US-10): Save the chosen language and load it on the next launch
/// (later with the shared_preferences package). Today it resets to Hebrew.
final ValueNotifier<Locale> appLocale = ValueNotifier(const Locale('he'));

/// Switches the app language. [languageCode] is 'he' or 'ar'.
void setAppLanguage(String languageCode) {
  appLocale.value = Locale(languageCode);
}
