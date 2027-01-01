// R-3: a yellow plate is found by its shape when OCR cannot read it. The
// plates here are drawn; no real plate may be in the repo.
import 'dart:io';
import 'dart:math';

import 'package:citylens_ai/media/image_ops.dart';
import 'package:citylens_ai/media/on_device_photo_processor.dart';
import 'package:citylens_ai/media/plate_shape.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'photo_processing_test.dart'
    show FakeFaceBoxDetector, FakePlateBoxDetector, variance;

final _yellow = img.ColorRgb8(215, 170, 50);
final _shade = img.ColorRgb8(90, 68, 50);
final _ink = img.ColorRgb8(25, 25, 25);

img.Image _street() => img.fill(
  img.Image(width: 1280, height: 960),
  color: img.ColorRgb8(110, 115, 120),
);

/// Draws a plate. [slant] moves every column down by that part of its x, like
/// a plate seen from the side.
void _plate(
  img.Image image, {
  int left = 500,
  int top = 400,
  int width = 120,
  int height = 30,
  double slant = 0,
  int digits = 7,
  int rows = 1,
  img.Color? color,
}) {
  for (var x = 0; x < width; x++) {
    for (var y = 0; y < height; y++) {
      // Every digit is a dark bar with a light gap after it, inside a border.
      final inRow = (y * rows % height) / height;
      final at = (x / width - 0.06) / 0.88 * digits;
      final ink =
          at >= 0 &&
          at < digits &&
          at % 1 < 0.45 &&
          inRow > 0.25 &&
          inRow < 0.7;
      image.setPixel(
        left + x,
        top + y + (x * slant).round(),
        ink ? _ink : color ?? _yellow,
      );
    }
  }
}

bool _covers(List<FaceBox> boxes, Rectangle<int> plate) => boxes.any(
  (b) =>
      b.left <= plate.left + 3 &&
      b.top <= plate.top + 3 &&
      b.left + b.width >= plate.right - 3 &&
      b.top + b.height >= plate.bottom - 3,
);

void main() {
  test('finds a near, a far and a shaded plate', () {
    for (final (width, height, color) in [
      (300, 70, _yellow),
      (120, 30, _yellow),
      (50, 14, _yellow),
      (120, 30, _shade),
    ]) {
      final image = _street();
      _plate(image, width: width, height: height, color: color);
      final boxes = findYellowPlates(image);
      expect(
        _covers(boxes, Rectangle(500, 400, width, height)),
        isTrue,
        reason: '$width x $height $color: $boxes',
      );
    }
  });

  test('finds a plate seen from the left and from the right', () {
    for (final slant in [0.4, -0.4]) {
      final image = _street();
      _plate(image, width: 60, height: 28, slant: slant);
      final drop = (59 * slant).round();
      expect(
        _covers(
          findYellowPlates(image),
          Rectangle(500, 400 + min(0, drop), 60, 28 + drop.abs()),
        ),
        isTrue,
        reason: 'slant $slant',
      );
    }
  });

  test('finds a two-line plate and every plate in the photo', () {
    final image = _street();
    _plate(image, width: 80, height: 50, rows: 2, digits: 4);
    _plate(image, left: 100, top: 700);
    _plate(image, left: 900, top: 120, width: 70, height: 20);
    final boxes = findYellowPlates(image);
    expect(_covers(boxes, const Rectangle(500, 400, 80, 50)), isTrue);
    expect(_covers(boxes, const Rectangle(100, 700, 120, 30)), isTrue);
    expect(_covers(boxes, const Rectangle(900, 120, 70, 20)), isTrue);
  });

  test('a plate at the edge of the photo', () {
    final image = _street();
    _plate(image, left: 0, top: 0);
    _plate(image, left: 1160, top: 930);
    expect(findYellowPlates(image).length, greaterThanOrEqualTo(2));
  });

  test('other things stay: plain yellow, a pole, a big wall, a grey sign', () {
    final image = _street();
    void rect(int x, int y, int w, int h) => img.fillRect(
      image,
      x1: x,
      y1: y,
      x2: x + w - 1,
      y2: y + h - 1,
      color: _yellow,
    );
    rect(100, 100, 120, 30);
    rect(300, 100, 20, 300);
    rect(600, 50, 640, 200);
    _plate(image, color: img.ColorRgb8(200, 200, 200));
    expect(findYellowPlates(image), isEmpty);
  });

  test('a photo without anything yellow, and a tiny one', () {
    expect(findYellowPlates(_street()), isEmpty);
    expect(findYellowPlates(img.Image(width: 1, height: 1)), isEmpty);
  });

  test('the photo is blurred there although OCR read nothing', () async {
    final folder = await Directory.systemTemp.createTemp('plate_shape_test_');
    addTearDown(() => folder.delete(recursive: true));
    final image = _street();
    _plate(image);
    final file = File('${folder.path}/photo.jpg');
    await file.writeAsBytes(img.encodeJpg(image, quality: 95));
    final jpeg = await OnDevicePhotoProcessor(
      faceDetector: FakeFaceBoxDetector(),
      plateDetector: FakePlateBoxDetector(),
      tempRoot: folder,
    ).process(file.path);
    final result = img.decodeJpg(jpeg)!;
    expect(variance(image, 520, 405, 20), greaterThan(1000));
    expect(variance(result, 520, 405, 20), lessThan(300));
  });

  test('a report looks for plates at 1920 and is saved at 1280', () async {
    final folder = await Directory.systemTemp.createTemp('plate_shape_test_');
    addTearDown(() => folder.delete(recursive: true));
    final faces = FakeFaceBoxDetector();
    final file = File('${folder.path}/photo.jpg');
    await file.writeAsBytes(
      img.encodeJpg(img.Image(width: 1920, height: 1440)),
    );
    final jpeg = await OnDevicePhotoProcessor(
      faceDetector: faces,
      plateDetector: FakePlateBoxDetector(),
      tempRoot: folder,
    ).process(file.path);
    expect(faces.seenImage!.width, 1920);
    expect(img.decodeJpg(jpeg)!.width, 1280);
  });
}
