import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'user_role.dart';

/// The role that the user picked on S-0 (FR-70), or null when nobody picked
/// one on this device yet.
///
/// It only decides what the login screen shows. It is never sent to the
/// server and gives no permission: the real role always comes from the
/// account (`AppUser.role`).
final ValueNotifier<UserRole?> chosenRole = ValueNotifier(null);

/// Key of the choice on the device (shared_preferences).
const String _key = 'chosen_role';

/// Loads the last choice, before the first frame: a returning user goes
/// straight to the login screen, without seeing S-0 for a moment.
Future<void> loadChosenRole() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    // byName would throw on an unknown value; then S-0 simply opens again.
    chosenRole.value = UserRole.values.asNameMap()[prefs.getString(_key)];
  } catch (e) {
    // Not fatal: the user picks again.
    debugPrint('Could not load the chosen role: $e');
  }
}

/// Keeps [role] for this run at once, and on the device for the next ones.
Future<void> chooseRole(UserRole role) async {
  chosenRole.value = role;
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, role.name);
  } catch (e) {
    debugPrint('Could not save the chosen role: $e');
  }
}
