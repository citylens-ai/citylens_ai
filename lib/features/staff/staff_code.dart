import 'dart:math';

// The fixed code, the first password and the hidden address of a worker
// (SF-20). None of them is ever logged, and the password is never stored.

/// No 0 and O, no 1, I and L: they look alike on paper and on a screen.
const String _codeLetters = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';

/// The same idea in both cases, for passwords: also no small l and o.
const String _passwordLetters =
    'ABCDEFGHJKMNPQRSTUVWXYZabcdefghijkmnpqrstuvwxyz23456789';

const int staffCodeLength = 8;
const int firstPasswordLength = 12;

String _pick(Random random, String letters, int length) =>
    [for (var i = 0; i < length; i++) letters[random.nextInt(letters.length)]]
        .join();

/// 31^8 codes, so nobody can find one by trying.
String newStaffCode([Random? random]) =>
    _pick(random ?? Random.secure(), _codeLetters, staffCodeLength);

/// About 70 bits, and always with a digit and both cases.
String newFirstPassword([Random? random]) {
  final source = random ?? Random.secure();
  while (true) {
    final password = _pick(source, _passwordLetters, firstPasswordLength);
    if (password.contains(RegExp('[A-Z]')) &&
        password.contains(RegExp('[a-z]')) &&
        password.contains(RegExp('[0-9]'))) {
      return password;
    }
  }
}

final RegExp _codePattern = RegExp('^[$_codeLetters]{$staffCodeLength}\$');

/// The code as it is saved, or null when [input] cannot be one. Small letters,
/// spaces and dashes are fine: people type it from paper.
String? normalizeStaffCode(String input) {
  final code = input.toUpperCase().replaceAll(
    RegExp(r'[\s\-\u2010-\u2015\u200E\u200F]'),
    '',
  );
  return _codePattern.hasMatch(code) ? code : null;
}

/// "ABCD-2345", easier to read and to type.
String formatStaffCode(String code) => code.length != staffCodeLength
    ? code
    : '${code.substring(0, 4)}-${code.substring(4)}';

/// Domains that nobody can ever own (RFC 2606 and 6761). The second one is
/// for the case that Firebase refuses the first.
const List<String> hiddenEmailDomains = [
  'staff.citylens.invalid',
  'staff-citylens.example.com',
];

/// The sign-in address of a worker without an email. It is random and not made
/// from the code, and it is never shown.
String newHiddenEmail(String domain, [Random? random]) =>
    '${_pick(random ?? Random.secure(), 'abcdefghjkmnpqrstuvwxyz23456789', 20)}'
    '@$domain';

bool isHiddenEmail(String email) => hiddenEmailDomains.any(
  (domain) => email.toLowerCase().endsWith('@$domain'),
);
