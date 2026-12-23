// Finds license plates in on-device OCR results (FR-23). Pure Dart: no
// ML Kit here, so every rule is unit tested.
//
// Plates we expect: Israeli with 7 digits (12-345-67) or 8 digits
// (123-45-678), on one line or two, and Palestinian: 6-1234-56, or with any
// letter at the end (6-1234-C).
//
// The rule is "when in doubt, blur" (team decision, R-3): a blurred date or
// phone number is acceptable, a readable plate is not. So there is no check
// of the exact plate layout. On a real phone OCR often read a plate with one
// character wrong ("123-45-67D", "J123-45-678") or lost, or gave the two
// rows of a plate as two lines, and an exact rule then missed the whole
// plate. Numbers with 5 digits or fewer (a house or a street light pole)
// stay readable, unless other digits are right next to them, or a letter
// follows 4 or 5 digits.

import 'dart:math';

import 'image_ops.dart';

/// A number with at least this many digits is blurred. This still finds an
/// 8-digit plate when OCR lost two digits.
const int minPlateDigits = 6;

/// At least this many of them must be real digits and not look-alike
/// letters, so a word such as "GOOGLE" is not a plate. It is also enough for
/// a number that ends with a letter: a Palestinian plate has 5 digits and a
/// letter, and OCR may misread one digit.
const int minRealDigits = 4;

/// Letters OCR gives for a digit: O for 0, B for 8, and so on.
const String digitLookAlikes = 'OoDQIlJZzASsGBT';

/// Characters OCR gives for the marks between the digit groups.
const String plateSeparators = '-–—_·•:.,;+/|\'"~ ';

/// Other characters allowed in one word: dirt, a screw or the glued "IL".
const int maxStrayCharacters = 2;

/// One word of OCR text and its box, in image pixels.
class OcrWord {
  const OcrWord(this.text, this.box);

  final String text;
  final FaceBox box;
}

/// The boxes to blur for the plates in OCR [lines] (each a list of words,
/// left to right).
///
/// 1. In each line, neighbouring words made of digits become one piece:
///    "IL 12 345 67" gives the piece "12 345 67".
/// 2. Pieces right above or right beside each other are joined: the rows of
///    a two-line plate, or a plate that OCR split into two lines.
/// 3. A group with enough digits is a plate, and gives one box. Fewer digits
///    are enough when a letter ends the number.
List<FaceBox> findPlateBoxes(List<List<OcrWord>> lines) {
  final groups = <List<_Piece>>[];
  for (final piece in lines.expand(_piecesOf)) {
    // Join every group this piece touches into one.
    final touching = [
      for (final group in groups)
        if (group.any((other) => _areNeighbours(piece.box, other.box))) group,
    ];
    groups.removeWhere(touching.contains);
    groups.add([piece, for (final group in touching) ...group]);
  }
  return [
    for (final group in groups)
      if (_isPlate(group)) _plateBox(group),
  ];
}

bool _isPlate(List<_Piece> group) =>
    _sum(group, (p) => p.realDigits) >= minRealDigits &&
    (_sum(group, (p) => p.digits) >= minPlateDigits ||
        group.any((p) => p.endsWithLetter));

FaceBox _plateBox(List<_Piece> group) {
  final box = _union([for (final piece in group) piece.box]);
  if (_sum(group, (p) => p.digits) > minPlateDigits) return box;
  // OCR may have lost two digits of an 8-digit plate, at either end. That
  // is more than the 20% margin of blurPlates covers, so widen the box.
  final extra = box.width / minPlateDigits;
  return FaceBox(
    max(0, box.left - extra),
    box.top,
    box.width + min(extra, box.left) + extra,
    box.height,
  );
}

/// A run of neighbouring words in one line that can be (part of) a plate.
class _Piece {
  _Piece(List<OcrWord> words)
    : box = _union([for (final word in words) word.box]),
      digits = _count(words, (c) => _isDigit(c) || _looksLikeDigit(c)),
      realDigits = _count(words, _isDigit),
      endsWithLetter = _endsWithLetter(words);

  final FaceBox box;
  final int digits;
  final int realDigits;

  /// The last letter of a Palestinian plate, also when it stands alone.
  final bool endsWithLetter;

  static bool _endsWithLetter(List<OcrWord> words) {
    final characters = words
        .expand((word) => word.text.split(''))
        .where((c) => _isDigit(c) || _isLetter(c));
    return characters.isNotEmpty && _isLetter(characters.last);
  }

  static int _count(List<OcrWord> words, bool Function(String) test) =>
      words.expand((word) => word.text.split('')).where(test).length;
}

List<_Piece> _piecesOf(List<OcrWord> line) {
  final pieces = <_Piece>[];
  var run = <OcrWord>[];
  void endRun() {
    final piece = run.isEmpty ? null : _Piece(run);
    // A piece without digits counts only as a letter that OCR put on its own
    // line; words such as "BOSS" do not.
    if (piece != null &&
        (piece.realDigits > 0 ||
            (run.length == 1 && _isSingleLetter(run.single.text)))) {
      pieces.add(piece);
    }
    run = [];
  }

  for (final word in line) {
    _canBeInPlate(word.text) ? run.add(word) : endRun();
  }
  endRun();
  return pieces;
}

/// True for a word of digits, look-alikes and separators. A few stray
/// characters are allowed only next to a real digit, so "IL" is not a plate
/// word but "IL12" is. A letter alone is allowed too: "6 1234 C".
bool _canBeInPlate(String word) {
  if (_isSingleLetter(word)) return true;
  final stray = word
      .split('')
      .where(
        (c) =>
            !_isDigit(c) && !_looksLikeDigit(c) && !plateSeparators.contains(c),
      )
      .length;
  if (stray == 0) return true;
  return stray <= maxStrayCharacters && word.split('').any(_isDigit);
}

bool _isDigit(String char) =>
    char.codeUnitAt(0) >= 0x30 && char.codeUnitAt(0) <= 0x39;

bool _isLetter(String char) => _letter.hasMatch(char);

final _letter = RegExp(r'\p{L}', unicode: true);

/// True for one letter, with or without separators around it ("-C").
bool _isSingleLetter(String word) {
  final characters = word.split('').where((c) => !plateSeparators.contains(c));
  return characters.length == 1 && _isLetter(characters.single);
}

bool _looksLikeDigit(String char) => digitLookAlikes.contains(char);

/// True when [a] and [b] are of a similar size and one is right above or
/// right beside the other. The distances are relative to the text height,
/// so the rule works for near and far plates.
bool _areNeighbours(FaceBox a, FaceBox b) {
  final small = min(a.height, b.height);
  if (max(a.height, b.height) > 2.5 * small) return false;
  final gapX = max(a.left, b.left) - min(a.left + a.width, b.left + b.width);
  final gapY = max(a.top, b.top) - min(a.top + a.height, b.top + b.height);
  // A negative gap is an overlap.
  final stacked = gapX <= -0.5 * min(a.width, b.width) && gapY <= 0.8 * small;
  final beside = gapY <= -0.5 * small && gapX <= 1.5 * small;
  return stacked || beside;
}

int _sum(List<_Piece> pieces, int Function(_Piece) value) =>
    pieces.fold(0, (sum, piece) => sum + value(piece));

FaceBox _union(List<FaceBox> boxes) {
  var left = double.infinity, top = double.infinity;
  var right = double.negativeInfinity, bottom = double.negativeInfinity;
  for (final box in boxes) {
    left = min(left, box.left);
    top = min(top, box.top);
    right = max(right, box.left + box.width);
    bottom = max(bottom, box.top + box.height);
  }
  return FaceBox(left, top, right - left, bottom - top);
}
