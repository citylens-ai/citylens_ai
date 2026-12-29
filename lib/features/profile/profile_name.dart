/// The rules for the name in the account (FR-57). Pure functions, so they are
/// easy to unit test.
library;

/// The limit in firestore.rules (`validName`).
const int maxNameLength = 60;

/// Any run of spaces, line breaks and other control characters.
final RegExp _gaps = RegExp(r'[\s\p{Cc}]+', unicode: true);

/// Invisible characters that can turn the text around it, or make a name that
/// looks empty. The joiner inside some emoji (U+200D) is not one of them.
final RegExp _invisible = RegExp(
  '[\u200B\u200E\u200F\u202A-\u202E\u2060\u2066-\u2069\uFEFF]',
);

/// The name as it is saved: one space between words, none around them. An
/// empty result means "no name".
String normalizeName(String input) =>
    input.replaceAll(_invisible, '').replaceAll(_gaps, ' ').trim();

/// Counts like Dart's `length` and not like a text field, where a joined emoji
/// is one character. This is never less than what the security rules count, so
/// the server does not refuse a name that the screen accepted.
bool isNameTooLong(String input) => normalizeName(input).length > maxNameLength;
