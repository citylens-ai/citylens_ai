// Pure-Dart image operations for the photo pipeline (package:image).
//
// No Flutter, no platform code: these functions run in a background isolate
// (Isolate.run) so the UI stays smooth, and they run in normal unit tests.

import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../models/photo.dart';

/// A rectangle to blur (a face, or a license plate) in pixels of the
/// prepared (upright, resized) image.
class FaceBox {
  const FaceBox(this.left, this.top, this.width, this.height);

  final double left;
  final double top;
  final double width;
  final double height;

  @override
  String toString() => 'FaceBox($left, $top, $width x $height)';
}

/// Decodes [bytes], turns the image upright (EXIF orientation), shrinks it
/// so the long side is at most [maxLongSide], and removes ALL metadata
/// (EXIF, including GPS location). Returns null when the bytes are not an
/// image.
img.Image? prepareImage(
  Uint8List bytes, {
  int maxLongSide = Photo.maxLongSide,
}) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) return null;

  // Phones often save the photo sideways plus an "orientation" tag.
  // bakeOrientation rotates the pixels, so the tag is no longer needed.
  var image = img.bakeOrientation(decoded);

  image = shrinkTo(image, maxLongSide);

  // Privacy: no metadata leaves the phone (GPS, camera model, time).
  image.exif = img.ExifData();
  image.iccProfile = null;
  image.textData = null;
  return image;
}

/// [image] with a long side of at most [maxLongSide]. A smaller one stays.
img.Image shrinkTo(img.Image image, int maxLongSide) {
  if (max(image.width, image.height) <= maxLongSide) return image;
  return img.copyResize(
    image,
    width: image.width >= image.height ? maxLongSide : null,
    height: image.height > image.width ? maxLongSide : null,
    interpolation: img.Interpolation.average, // best for shrinking
  );
}

/// Blurs every box in [faces] so a face cannot be recognized.
/// Each box is grown by [margin] (25% on each side) to cover hair and chin,
/// then pixelated into large blocks and blurred. Works in place.
void blurFaces(img.Image image, List<FaceBox> faces, {double margin = 0.25}) =>
    blurBoxes(image, faces, margin: margin);

/// Blurs every license plate box so it cannot be read (FR-23). The box is
/// grown by [margin] (20% on each side): OCR boxes hug the digits.
void blurPlates(img.Image image, List<FaceBox> plates, {double margin = 0.2}) =>
    blurBoxes(image, plates, margin: margin);

/// Grows each box by [margin] on each side, then pixelates and blurs it.
/// Works in place.
void blurBoxes(img.Image image, List<FaceBox> boxes, {required double margin}) {
  for (final face in boxes) {
    final growX = face.width * margin;
    final growY = face.height * margin;
    final left = max(0, (face.left - growX).floor());
    final top = max(0, (face.top - growY).floor());
    final right = min(image.width, (face.left + face.width + growX).ceil());
    final bottom = min(image.height, (face.top + face.height + growY).ceil());
    final width = right - left;
    final height = bottom - top;
    if (width <= 0 || height <= 0) continue;

    // About 6 blocks across the face: far too coarse to recognize anyone,
    // and the blur on top removes the block edges.
    final block = max(4, max(width, height) ~/ 6);
    final region = img.copyCrop(
      image,
      x: left,
      y: top,
      width: width,
      height: height,
    );
    img.pixelate(region, size: block, mode: img.PixelateMode.average);
    img.gaussianBlur(region, radius: max(2, block ~/ 2));
    img.compositeImage(image, region, dstX: left, dstY: top);
  }
}

/// Encodes [image] as JPEG, as small as needed: the quality goes down from
/// 85 until the file is at most [Photo.targetBytes]. If even quality 50 is
/// not below [Photo.maxBytes], the image is shrunk by 20% and tried again.
/// Returns the first result within the target, or else the smallest one
/// below the hard limit. Throws a [StateError] if the limit cannot be met.
Uint8List encodeWithinBudget(
  img.Image image, {
  int targetBytes = Photo.targetBytes,
  int maxBytes = Photo.maxBytes,
}) {
  var current = image;
  for (var round = 0; round < 6; round++) {
    Uint8List? belowLimit;
    for (var quality = 85; quality >= 50; quality -= 10) {
      final jpeg = img.encodeJpg(current, quality: quality);
      if (jpeg.length <= targetBytes) return jpeg;
      if (jpeg.length < maxBytes) belowLimit = jpeg; // smallest so far
    }
    // Closest to the target that is still below the hard limit.
    if (belowLimit != null) return belowLimit;
    current = img.copyResize(
      current,
      width: (current.width * 0.8).round(),
      interpolation: img.Interpolation.average,
    );
  }
  throw StateError('Could not compress the photo below $maxBytes bytes');
}

/// A smaller copy of an already blurred photo, for the photos that are not the
/// main one (FR-73). A photo that is small enough stays as it is.
Future<Uint8List> shrinkExtraPhoto(Uint8List jpeg) async {
  if (jpeg.length <= Photo.extraTargetBytes) return jpeg;
  return Isolate.run(() {
    final image = prepareImage(jpeg, maxLongSide: Photo.extraLongSide);
    if (image == null) throw StateError('Not an image');
    return encodeWithinBudget(image, targetBytes: Photo.extraTargetBytes);
  });
}
