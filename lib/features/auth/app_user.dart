import 'user_role.dart';

/// The signed-in user: Firebase Auth account + the `users/{uid}` document.
class AppUser {
  const AppUser({
    required this.uid,
    required this.email,
    required this.role,
    this.name,
    this.language,
    this.profileExists = true,
  });

  final String uid;
  final String email;
  final UserRole role;

  /// The name the user chose in the personal area (FR-57), or null.
  final String? name;

  /// The language saved in the account ('he', 'ar' or 'en'), or null if
  /// the account has none yet (FR-2).
  final String? language;

  /// False for a moment right after sign-up: Firebase signs the user in
  /// before the app has written `users/{uid}`. Until the document exists,
  /// nothing can be updated in it.
  final bool profileExists;
}
