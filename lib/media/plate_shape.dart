// Finds yellow license plates by colour and shape, without reading them
// (FR-23, R-3). Pure Dart: it runs in a background isolate and in unit tests.
//
// Text recognition cannot read a plate that is far away or seen from the
// side, but a person often still can. In 12 photos of real cars it found
// nothing in 8, and the plate stayed readable. Such a plate is still a yellow
// area with an even height and dark digits on it, and this is what we look for.
//
// Yellow plates only: a white plate is found only when its digits are read.
// The numbers below were chosen on those 12 photos.

import 'dart:math';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import 'image_ops.dart';

/// How strong the yellow is, from 0 (grey) to 1. Every level is tried: a low
/// one finds a plate in the shade, a high one separates a plate from a
/// yellowish car or wall.
const List<double> _yellowLevels = [0.25, 0.35, 0.5];

/// The smallest plate we look for, in pixels. Smaller digits are unreadable.
const int _minWidth = 16, _minHeight = 7;

/// A plate is wider than high, also a two-line one or one seen from the side.
const double _minRatio = 1.1, _maxRatio = 6.5;

/// The widest plate, as a part of the photo.
const double _maxWidthShare = 0.45;

/// The part of the columns that must have about the same height. The left and
/// right edges of a plate stay upright from every side, so this also holds
/// for a slanted plate.
const double _minEven = 0.85;

/// The part of the plate that must be yellow; the rest is digits.
const double _minFill = 0.8;

/// How often a line along the plate must change between light and dark.
/// Three digits give six changes; a plain yellow area gives almost none.
const int _minChanges = 6;

/// The boxes of everything in [image] that looks like a yellow plate.
List<FaceBox> findYellowPlates(img.Image image) {
  final width = image.width, height = image.height;
  final yellow = Uint8List(width * height);
  final light = Uint8List(width * height);
  final rgb = image.getBytes(order: img.ChannelOrder.rgb);
  for (var i = 0, at = 0; i < yellow.length; i++, at += 3) {
    final r = rgb[at], g = rgb[at + 1], b = rgb[at + 2];
    light[i] = (r * 3 + g * 6 + b) ~/ 10;
    // Yellow: red and green are close, and blue is the lowest.
    if (r >= 45 && b < g && g * 100 >= r * 58 && g * 100 <= r * 112) {
      yellow[i] = 255 - 255 * b ~/ max(r, g);
    }
  }

  final found = <FaceBox>[];
  final seen = Uint8List(width * height);
  final area = Int32List(width * height);
  for (final (round, level) in _yellowLevels.indexed) {
    final least = (level * 255).round();
    final mark = round + 1;
    for (var start = 0; start < yellow.length; start++) {
      if (yellow[start] < least || seen[start] == mark) continue;
      // Collect the connected yellow area; area[0..size] is also the queue.
      var size = 1;
      area[0] = start;
      seen[start] = mark;
      for (var next = 0; next < size; next++) {
        final x = area[next] % width, y = area[next] ~/ width;
        for (var ny = max(0, y - 1); ny <= min(height - 1, y + 1); ny++) {
          for (var nx = max(0, x - 1); nx <= min(width - 1, x + 1); nx++) {
            final i = ny * width + nx;
            if (yellow[i] >= least && seen[i] != mark) {
              seen[i] = mark;
              area[size++] = i;
            }
          }
        }
      }
      if (size < _minWidth * _minHeight * _minFill) continue;
      final box = _plateBox(Int32List.sublistView(area, 0, size), light, width);
      if (box != null) found.add(box);
    }
  }
  return found;
}

/// The box around the connected [area] when it looks like a plate, else null.
FaceBox? _plateBox(Int32List area, Uint8List light, int imageWidth) {
  var left = imageWidth, right = 0;
  for (final i in area) {
    left = min(left, i % imageWidth);
    right = max(right, i % imageWidth);
  }
  final width = right - left + 1;
  if (width < _minWidth || width > imageWidth * _maxWidthShare) return null;

  // The first and last yellow row of every column. The area is connected, so
  // no column is empty.
  final top = Int32List(width)..fillRange(0, width, 1 << 30);
  final bottom = Int32List(width);
  for (final i in area) {
    final x = i % imageWidth - left, y = i ~/ imageWidth;
    top[x] = min(top[x], y);
    bottom[x] = max(bottom[x], y);
  }
  final heights = [for (var x = 0; x < width; x++) bottom[x] - top[x] + 1];
  final height = ([...heights]..sort())[width ~/ 2];
  final ratio = width / height;
  if (height < _minHeight || ratio < _minRatio || ratio > _maxRatio) {
    return null;
  }
  final even = heights.where((h) => h > height * 0.65 && h < height * 1.35);
  if (even.length < width * _minEven) return null;
  final all = heights.fold(0, (sum, h) => sum + h);
  if (area.length < all * _minFill) return null;
  if (!_hasDigits(light, imageWidth, left, top, bottom)) return null;

  final boxTop = top.reduce(min), boxBottom = bottom.reduce(max);
  return FaceBox(
    left.toDouble(),
    boxTop.toDouble(),
    width.toDouble(),
    (boxBottom - boxTop + 1).toDouble(),
  );
}

/// True when some line along the plate, parallel to its edges, changes often
/// enough between light and dark. Several lines are tried, because the middle
/// of a two-line plate is empty.
bool _hasDigits(
  Uint8List light,
  int imageWidth,
  int left,
  Int32List top,
  Int32List bottom,
) {
  final values = Uint8List.fromList([
    for (var x = 0; x < top.length; x++)
      for (var y = top[x]; y <= bottom[x]; y++)
        light[y * imageWidth + left + x],
  ])..sort();
  final dark = values[values.length ~/ 10];
  final bright = values[values.length * 9 ~/ 10];
  if (dark > bright * 0.8) return false;

  final low = dark + (bright - dark) * 0.4;
  final high = dark + (bright - dark) * 0.6;
  for (final part in const [0.3, 0.4, 0.5, 0.6, 0.7]) {
    bool? isDark;
    var changes = 0;
    for (var x = 0; x < top.length; x++) {
      final y = (top[x] + (bottom[x] - top[x]) * part).round();
      final value = light[y * imageWidth + left + x];
      // Between low and high nothing changes, so noise is not counted.
      final now = value < low ? true : (value > high ? false : isDark);
      if (isDark != null && now != isDark) changes++;
      isDark = now;
    }
    if (changes >= _minChanges) return true;
  }
  return false;
}
