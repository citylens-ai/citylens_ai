import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// "Remember me" on S-1 (FR-1): the email of the last login, kept on this
/// device only. The password is never saved by the app.

/// How long the email is kept after the last use of the app while signed in
/// (the login itself, or any later use).
const Duration rememberedEmailLifetime = Duration(days: 30);

const String _emailKey = 'remembered_email';
const String _savedAtKey = 'remembered_email_saved_at';

/// The saved email, or null when there is none or it is too old.
/// An email that is too old is also deleted from the device.
Future<String?> loadRememberedEmail({DateTime? now}) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final email = prefs.getString(_emailKey);
    if (email == null) return null;

    final savedAt = prefs.getInt(_savedAtKey);
    if (savedAt != null) {
      final age = (now ?? DateTime.now()).difference(
        DateTime.fromMillisecondsSinceEpoch(savedAt),
      );
      // A negative age means that the device clock was moved back: the real
      // age is unknown, so the email counts as too old.
      if (!age.isNegative && age < rememberedEmailLifetime) return email;
    }
    await forgetEmail();
    return null;
  } catch (e) {
    // Not fatal: the user types the email.
    debugPrint('Could not load the remembered email: $e');
    return null;
  }
}

/// Saves [email] after a successful login. The 30 days start again.
Future<void> rememberEmail(String email, {DateTime? now}) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(
      _savedAtKey,
      (now ?? DateTime.now()).millisecondsSinceEpoch,
    );
    await prefs.setString(_emailKey, email);
  } catch (e) {
    debugPrint('Could not save the email: $e');
  }
}

/// The app was used while signed in: the 30 days start again. Does nothing
/// when no email is saved.
Future<void> keepRememberedEmail({DateTime? now}) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    if (!prefs.containsKey(_emailKey)) return;
    await prefs.setInt(
      _savedAtKey,
      (now ?? DateTime.now()).millisecondsSinceEpoch,
    );
  } catch (e) {
    debugPrint('Could not update the remembered email: $e');
  }
}

/// Deletes the saved email from the device.
Future<void> forgetEmail() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_emailKey);
    await prefs.remove(_savedAtKey);
  } catch (e) {
    debugPrint('Could not delete the saved email: $e');
  }
}
