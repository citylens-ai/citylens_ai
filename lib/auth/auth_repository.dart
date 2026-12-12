import '../models/app_user.dart';

/// Why an auth action failed. The UI turns each value into a translated
/// message, so the repository never returns user-facing text.
enum AuthFailure {
  /// Wrong email or password. Firebase does not say which one, on purpose,
  /// so nobody can find out which emails have an account.
  invalidCredentials,
  emailAlreadyInUse,
  invalidEmail,
  weakPassword,
  tooManyRequests,
  network,
  unknown,
}

class AuthException implements Exception {
  const AuthException(this.failure);

  final AuthFailure failure;

  @override
  String toString() => 'AuthException(${failure.name})';
}

/// Everything the app needs from the login backend (FR-1).
///
/// The app talks only to this interface. The real one is
/// [FirebaseAuthRepository]; tests use a fake one, so they run without
/// a network or a Firebase project.
abstract class AuthRepository {
  /// The signed-in user, or null when signed out. Emits a new value on
  /// every sign-in, sign-out and role change.
  Stream<AppUser?> userChanges();

  /// Throws [AuthException] on failure. [language] is the current app
  /// language; it is used only if the account document is still missing
  /// and has to be written now.
  Future<void> signIn({
    required String email,
    required String password,
    required String language,
  });

  /// Creates the account and its `users/{uid}` document with the role
  /// "resident" and [language] (the current app language), then signs the
  /// user in. Throws [AuthException] on failure.
  Future<void> signUp({
    required String email,
    required String password,
    required String language,
  });

  /// Sends a password reset link. Succeeds also when no account uses
  /// [email], so the app does not reveal which emails are registered.
  Future<void> sendPasswordReset({required String email});

  Future<void> signOut();

  /// Saves [languageCode] ('he', 'ar' or 'en') in the account of [uid], so
  /// it is loaded at the next sign-in, also on another device (FR-2).
  Future<void> saveLanguage({
    required String uid,
    required String languageCode,
  });
}
