/// Input checks for the login and sign-up forms (FR-1).
/// Pure functions, so they are easy to unit test.
library;

/// Firebase Authentication rejects shorter passwords.
const int minPasswordLength = 6;

/// A simple shape check: something@something.something, no spaces.
/// Firebase does the final check when the account is created.
final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

/// Trims spaces and lowercases, so "Name@Mail.com " and "name@mail.com"
/// are the same account.
String normalizeEmail(String email) => email.trim().toLowerCase();

enum EmailError { empty, invalid }

enum PasswordError { empty, tooShort }

EmailError? validateEmail(String email) {
  final value = normalizeEmail(email);
  if (value.isEmpty) return EmailError.empty;
  if (!_emailPattern.hasMatch(value)) return EmailError.invalid;
  return null;
}

/// On sign-up the length is checked as well; on login only "not empty",
/// so an old account is never blocked by a newer rule.
PasswordError? validatePassword(String password, {bool checkLength = true}) {
  if (password.isEmpty) return PasswordError.empty;
  if (checkLength && password.length < minPasswordLength) {
    return PasswordError.tooShort;
  }
  return null;
}
