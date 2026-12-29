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
    this.emailVerified = false,
    this.hasPassword = true,
    this.hasGoogle = false,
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

  /// The user opened the link of a verification email, or signed in with the
  /// Google account of this address (FR-72). It gives no permission.
  final bool emailVerified;

  /// How this account can sign in. At least one of the two is true.
  final bool hasPassword;
  final bool hasGoogle;
}
