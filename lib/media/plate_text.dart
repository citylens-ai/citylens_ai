// Finds Israeli license plates in on-device OCR results (FR-23). Pure Dart:
// no ML Kit here, so every rule is unit tested.
//
// Israeli plates have 7 digits (12-345-67) or 8 digits (123-45-678). OCR
// often reads the hyphens as dots, colons or spaces, may drop one, and may
// split a plate into two or three "words" (or put the blue "IL" strip on the
// same line). Blurring too much (for example a price) is harmless; missing a
// plate is a privacy problem (R-3), so the rules lean towards "plate".

import 'dart:math';

import 'image_ops.dart';

/// The characters OCR may give for the hyphen between the digit groups.
const String plateSeparators = '-·:. ';

/// The digit groups of the two plate layouts, left to right.
const List<List<int>> plateLayouts = [
  [2, 3, 2],
  [3, 2, 3],
];

/// True when [text] can be an Israeli plate: only digits and
/// [plateSeparators], 7 or 8 digits, and the digit groups fit a plate
/// layout. A missing separator is allowed ("12-34567"), but a date such as
/// "13.12.2026" (2-2-4) is not a plate.
bool isPlateText(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return false;
  for (final rune in trimmed.runes) {
    final char = String.fromCharCode(rune);
    if (!_isDigit(char) && !plateSeparators.contains(char)) return false;
  }
  final groups = [
    for (final group in trimmed.split(
      RegExp('[${RegExp.escape(plateSeparators)}]+'),
    ))
      if (group.isNotEmpty) group.length,
  ];
  final digits = groups.fold(0, (sum, length) => sum + length);
  if (digits != 7 && digits != 8) return false;
  return plateLayouts.any((layout) => _fits(groups, layout));
}

bool _isDigit(String char) =>
    char.codeUnitAt(0) >= 0x30 && char.codeUnitAt(0) <= 0x39;

/// True when [groups] are [layout] with some separators missing, that is,
/// every group is a sum of neighbouring layout groups ("12-34567" is 2 and
/// 3+2 of 2-3-2).
bool _fits(List<int> groups, List<int> layout) {
  var at = 0;
  for (final group in groups) {
    var sum = 0;
    while (sum < group && at < layout.length) {
      sum += layout[at++];
    }
    if (sum != group) return false;
  }
  return at == layout.length;
}

/// One word of OCR text and its box, in image pixels.
class OcrWord {
  const OcrWord(this.text, this.box);

  final String text;
  final FaceBox box;
}

/// The boxes of the plates in OCR [lines] (each a list of words, left to
/// right). Checks the whole line, and every run of neighbouring words that
/// has only digits and separators, so "IL 12-345-67" and a plate split into
/// "12" "345" "67" are both found. Each plate gives one box.
List<FaceBox> findPlateBoxes(List<List<OcrWord>> lines) {
  final boxes = <FaceBox>[];
  for (final line in lines) {
    if (line.isEmpty) continue;
    if (isPlateText(line.map((w) => w.text).join(' '))) {
      boxes.add(_union(line));
      continue;
    }
    // The longest plate run that starts at each word; then skip past it.
    var start = 0;
    while (start < line.length) {
      var found = 0;
      for (var end = start + 1; end <= line.length; end++) {
        final text = line.sublist(start, end).map((w) => w.text).join(' ');
        if (!_onlyPlateCharacters(text)) break;
        if (isPlateText(text)) found = end;
      }
      if (found > 0) {
        boxes.add(_union(line.sublist(start, found)));
        start = found;
      } else {
        start++;
      }
    }
  }
  return boxes;
}

bool _onlyPlateCharacters(String text) => text.runes.every((rune) {
  final char = String.fromCharCode(rune);
  return _isDigit(char) || plateSeparators.contains(char);
});

FaceBox _union(List<OcrWord> words) {
  var left = double.infinity, top = double.infinity;
  var right = double.negativeInfinity, bottom = double.negativeInfinity;
  for (final word in words) {
    left = min(left, word.box.left);
    top = min(top, word.box.top);
    right = max(right, word.box.left + word.box.width);
    bottom = max(bottom, word.box.top + word.box.height);
  }
  return FaceBox(left, top, right - left, bottom - top);
}
