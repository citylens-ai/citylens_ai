import 'user_role.dart';

/// The signed-in user: Firebase Auth account + the `users/{uid}` document.
class AppUser {
  const AppUser({
    required this.uid,
    required this.email,
    required this.role,
    this.language,
  });

  final String uid;
  final String email;
  final UserRole role;

  /// The language saved in the account ('he', 'ar' or 'en'), or null if
  /// the account has none yet (FR-2).
  final String? language;
}
