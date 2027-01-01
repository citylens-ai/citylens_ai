import 'app_user.dart';

/// Why an auth action failed. The UI turns each value into a translated
/// message, so the repository never returns user-facing text.
enum AuthFailure {
  /// Wrong email or password. Firebase does not say which one, on purpose,
  /// so nobody can find out which emails have an account.
  invalidCredentials,

  /// The signed-in user typed a wrong current password (FR-58).
  wrongCurrentPassword,
  emailAlreadyInUse,
  invalidEmail,
  weakPassword,
  tooManyRequests,
  network,

  /// Google sign-in (SF-18). The user closed the choice of an account.
  googleCancelled,

  /// No Google Play services, or this build is not set up for Google.
  googleUnavailable,

  /// The account is disabled. Said only after a Google sign-in, which proves
  /// whose account it is. With a password it stays [invalidCredentials].
  accountDisabled,

  /// Firebase does not connect this Google account by itself to an account
  /// with the same email and a password.
  accountHasPassword,

  /// The picked Google account already belongs to another account.
  googleInUse,

  /// The user picked another Google account than the connected one.
  googleOtherAccount,

  /// Deleting the account (SF-25) stopped in the middle. The data is gone or
  /// partly gone, the sign-in still works, and trying again finishes it.
  deletionUnfinished,

  /// The identity was checked too long ago. Nothing was deleted.
  identityExpired,

  /// Only residents delete their account; the management closes the others.
  staffAccount,
  unknown,
}

/// The answer of [AuthRepository.confirmIdentity].
enum IdentityCheck {
  confirmed,

  /// An earlier deletion did finish, only its answer never arrived. The user
  /// was signed out now.
  alreadyDeleted,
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
  /// every sign-in, sign-out and change of the role, name or language.
  Stream<AppUser?> userChanges();

  /// Throws [AuthException] on failure. [language] is the current app
  /// language; it is used only if the account document is still missing
  /// and has to be written now.
  Future<void> signIn({
    required String email,
    required String password,
    required String language,
  });

  /// Like [signIn], for a worker's fixed code (SF-20). A code that does not
  /// exist fails exactly like a wrong password.
  Future<void> signInWithCode({
    required String code,
    required String password,
    required String language,
  });

  /// Like [sendPasswordReset], for a worker's code. Succeeds also when the code
  /// does not exist or its account has no email.
  Future<void> sendPasswordResetByCode({required String code});

  /// Creates the account and its `users/{uid}` document with the role
  /// "resident" and [language] (the current app language), then signs the
  /// user in. Throws [AuthException] on failure.
  Future<void> signUp({
    required String email,
    required String password,
    required String language,
  });

  /// Whether this build has Google sign-in (SF-18). When false, the app shows
  /// nothing about Google and the Google methods must not be called.
  bool get googleAvailable;

  /// Lets the user pick a Google account and signs in with it. A new account
  /// is a resident, like in [signUp]; an existing one keeps its role. Throws
  /// [AuthException] on failure.
  Future<void> signInWithGoogle({required String language});

  /// Checks [currentPassword], lets the user pick a Google account, and adds
  /// it as a second way to sign in. The password stays. Throws
  /// [AuthException] on failure, and then nothing was changed.
  Future<void> linkGoogle({required String currentPassword});

  /// Adds a password to an account that has only Google, after the user picked
  /// that Google account again. Google stays. Throws [AuthException] on
  /// failure, and then nothing was changed.
  Future<void> addPassword({required String newPassword});

  /// Sends a password reset link. Succeeds also when no account uses
  /// [email], so the app does not reveal which emails are registered.
  Future<void> sendPasswordReset({required String email});

  /// Signs out of the app, and forgets the Google account on this phone.
  Future<void> signOut();

  /// Sends an email with a verification link to the signed-in user, in
  /// [language] (FR-72). Throws [AuthException] on failure.
  Future<void> sendEmailVerification({required String language});

  /// Asks the server about the signed-in account, for example whether the
  /// email was verified meanwhile. The answer arrives in [userChanges].
  Future<void> refreshAccount();

  /// Saves [name] in the account of [uid]; an empty name removes it (FR-57).
  /// Completes only when the server answered, so offline it can wait for a
  /// long time. Throws [AuthException] on failure.
  Future<void> saveName({required String uid, required String name});

  /// Checks [currentPassword] and then replaces it (FR-58). The user stays
  /// signed in on this device. Throws [AuthException] on failure.
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });

  /// Checks that the signed-in user is the owner of the account, before
  /// [deleteAccount] (SF-25). A null [currentPassword]: with Google. Throws
  /// [AuthException] on failure.
  Future<IdentityCheck> confirmIdentity({String? currentPassword});

  /// Deletes the account of a resident for ever, at most 4 minutes after
  /// [confirmIdentity], and signs out. Needs a connection. Throws
  /// [AuthException] on failure: with [AuthFailure.deletionUnfinished] the user
  /// must try again, with any other one nothing was deleted.
  Future<void> deleteAccount();

  /// The worker of [uid] answered the message about the first password.
  Future<void> finishFirstPassword({required String uid});

  /// The address that waits for its link, or null (SF-20).
  Future<String?> waitingEmail({required String code});

  /// Checks [currentPassword] and sends a link to [newEmail]. The address of
  /// the account changes only when the link is opened, and then the user has to
  /// sign in again. [code] works before, during and after that. Throws
  /// [AuthException] on failure.
  Future<void> changeEmail({
    required String code,
    required String currentPassword,
    required String newEmail,
    required String language,
  });

  /// Saves [languageCode] ('he', 'ar' or 'en') in the account of [uid], so
  /// it is loaded at the next sign-in, also on another device (FR-2).
  Future<void> saveLanguage({
    required String uid,
    required String languageCode,
  });
}
