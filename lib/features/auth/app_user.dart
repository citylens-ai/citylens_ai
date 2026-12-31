import '../staff/staff_code.dart';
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
    this.staffCode,
    this.active = true,
    this.firstPassword = false,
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

  /// The fixed code of a worker that a manager added (SF-20), or null.
  final String? staffCode;

  /// False after a manager removed the worker (SF-21). The security rules
  /// refuse the account then; the app only explains it.
  final bool active;

  /// The worker still has the password from the manager and was not asked yet
  /// whether to change it.
  final bool firstPassword;

  /// The account has a real address. A worker without an email has a hidden one
  /// that is never shown.
  bool get hasEmail => email.isNotEmpty && !isHiddenEmail(email);
}
