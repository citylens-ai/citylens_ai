import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:citylens_ai/media/face_box_detector.dart';
import 'package:citylens_ai/media/image_ops.dart';
import 'package:citylens_ai/media/on_device_photo_processor.dart';
import 'package:citylens_ai/media/photo_processor.dart';
import 'package:citylens_ai/media/plate_detector.dart';
import 'package:citylens_ai/models/photo.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'fakes/fake_photo_processor.dart';

/// A "photo" with random noise: noise compresses badly, so it is a hard
/// case for the size budget.
img.Image noisyImage(int width, int height, {int seed = 1}) {
  final random = Random(seed);
  final image = img.Image(width: width, height: height);
  for (final pixel in image) {
    pixel
      ..r = random.nextInt(256)
      ..g = random.nextInt(256)
      ..b = random.nextInt(256);
  }
  return image;
}

/// A JPEG with EXIF data like a phone photo: GPS position, camera model
/// and an orientation tag ("rotate 90 degrees to show it upright").
Uint8List phoneJpeg(int width, int height) {
  final image = noisyImage(width, height);
  image.exif.imageIfd.orientation = 6;
  image.exif.imageIfd['Model'] = img.IfdValueAscii('TestPhone');
  image.exif.gpsIfd.setGpsLocation(latitude: 32.70, longitude: 35.30);
  return img.encodeJpg(image, quality: 90);
}

/// Pixel variance of a square: high for a sharp pattern, low after blur.
double variance(img.Image image, int x0, int y0, int size) {
  final values = <num>[
    for (var y = y0; y < y0 + size; y++)
      for (var x = x0; x < x0 + size; x++) image.getPixel(x, y).luminance,
  ];
  final mean = values.reduce((a, b) => a + b) / values.length;
  return values.map((v) => (v - mean) * (v - mean)).reduce((a, b) => a + b) /
      values.length;
}

/// Records what the pipeline asks it to detect, and returns [faces].
class FakeFaceBoxDetector implements FaceBoxDetector {
  FakeFaceBoxDetector({this.faces = const [], this.error});

  final List<FaceBox> faces;
  final Object? error;
  final List<String> paths = [];
  img.Image? seenImage;

  @override
  Future<List<FaceBox>> detect(String imagePath) async {
    paths.add(imagePath);
    seenImage = img.decodeJpg(File(imagePath).readAsBytesSync());
    if (error != null) throw error!;
    return faces;
  }

  @override
  Future<void> close() async {}
}

/// Returns [plates], or throws [error] (SF-2 plate blur, FR-23).
class FakePlateBoxDetector implements PlateBoxDetector {
  FakePlateBoxDetector({this.plates = const [], this.error});

  final List<FaceBox> plates;
  final Object? error;
  final List<String> paths = [];

  @override
  Future<List<FaceBox>> detect(String imagePath) async {
    paths.add(imagePath);
    if (error != null) throw error!;
    return plates;
  }

  @override
  Future<void> close() async {}
}

void main() {
  group('prepareImage', () {
    test('turns the photo upright, shrinks it and removes all EXIF', () {
      // Stored landscape 2000x1500 with "rotate 90": upright it is portrait.
      final image = prepareImage(phoneJpeg(2000, 1500))!;
      expect(image.width, 960);
      expect(image.height, Photo.maxLongSide);
      expect(image.exif.isEmpty, isTrue);
    });

    test('keeps small photos at their size', () {
      final small = img.encodeJpg(noisyImage(800, 600));
      final image = prepareImage(small)!;
      expect((image.width, image.height), (800, 600));
    });

    test('returns null for bytes that are not an image', () {
      expect(prepareImage(Uint8List.fromList([1, 2, 3, 4])), isNull);
    });
  });

  group('blurFaces', () {
    test('blurs inside the face box and leaves the rest untouched', () {
      // A sharp checkerboard everywhere.
      final image = img.Image(width: 400, height: 300);
      for (final p in image) {
        final dark = ((p.x ~/ 4) + (p.y ~/ 4)).isEven;
        p
          ..r = dark ? 0 : 255
          ..g = dark ? 0 : 255
          ..b = dark ? 0 : 255;
      }
      final before = image.clone();
      blurFaces(image, const [FaceBox(100, 100, 80, 80)]);

      // Inside the face: the pattern is gone.
      expect(
        variance(image, 120, 120, 40),
        lessThan(variance(before, 120, 120, 40) / 20),
      );
      // Far outside the box (and its 25% margin): unchanged.
      expect(image.getPixel(10, 10), before.getPixel(10, 10));
      expect(image.getPixel(390, 290), before.getPixel(390, 290));
    });

    test('a box partly outside the image is clipped, not an error', () {
      final image = noisyImage(200, 200);
      blurFaces(image, const [FaceBox(-50, 150, 120, 120)]);
      blurFaces(image, const [FaceBox(500, 500, 10, 10)]); // fully outside
    });
  });

  group('encodeWithinBudget', () {
    test('a hard (noisy) 1280 px photo still ends below 900 KB', () {
      final jpeg = encodeWithinBudget(noisyImage(1280, 960));
      expect(jpeg.length, lessThan(Photo.maxBytes));
      expect(img.decodeJpg(jpeg), isNotNull);
    });

    test('a simple photo reaches the 300 KB target', () {
      final image = img.Image(width: 1280, height: 960);
      img.fill(image, color: img.ColorRgb8(90, 120, 150));
      expect(
        encodeWithinBudget(image).length,
        lessThanOrEqualTo(Photo.targetBytes),
      );
    });

    test('shrinks the image when quality alone is not enough', () {
      final jpeg = encodeWithinBudget(
        noisyImage(1280, 960),
        targetBytes: 60 * 1024,
        maxBytes: 80 * 1024,
      );
      expect(jpeg.length, lessThan(80 * 1024));
      expect(img.decodeJpg(jpeg)!.width, lessThan(1280));
    });
  });

  group('OnDevicePhotoProcessor', () {
    late Directory temp;
    late Directory workRoot;

    setUp(() {
      temp = Directory.systemTemp.createTempSync('citylens_test_');
      workRoot = Directory('${temp.path}/work')..createSync();
    });
    tearDown(() => temp.deleteSync(recursive: true));

    File inputFile(List<int> bytes) =>
        File('${temp.path}/camera.jpg')..writeAsBytesSync(bytes);

    test(
      'returns a small, upright JPEG without EXIF and deletes all temp files',
      () async {
        final input = inputFile(phoneJpeg(2000, 1500));
        final detector = FakeFaceBoxDetector(
          faces: const [FaceBox(300, 400, 200, 200)],
        );
        final processor = OnDevicePhotoProcessor(
          faceDetector: detector,
          plateDetector: FakePlateBoxDetector(),
          tempRoot: workRoot,
        );

        final jpeg = await processor.process(input.path);

        // The detector saw the upright, resized copy (not the original).
        expect(detector.seenImage!.width, 1440);
        expect(detector.seenImage!.height, 1920);
        expect(detector.seenImage!.exif.gpsIfd.isEmpty, isTrue);

        final result = img.decodeJpg(jpeg)!;
        expect(
          max(result.width, result.height),
          lessThanOrEqualTo(Photo.maxLongSide),
        );
        expect(jpeg.length, lessThan(Photo.maxBytes));
        expect(result.exif.isEmpty, isTrue, reason: 'no GPS or camera data');

        expect(input.existsSync(), isFalse, reason: 'the original is deleted');
        expect(
          workRoot.listSync(),
          isEmpty,
          reason: 'the temp copy is deleted',
        );
      },
    );

    test(
      'fails closed when face detection fails, and still deletes the input',
      () async {
        final input = inputFile(phoneJpeg(1000, 800));
        final processor = OnDevicePhotoProcessor(
          faceDetector: FakeFaceBoxDetector(
            error: StateError('ML Kit missing'),
          ),
          plateDetector: FakePlateBoxDetector(),
          tempRoot: workRoot,
        );
        await expectLater(
          processor.process(input.path),
          throwsA(
            isA<PhotoProcessingException>().having(
              (e) => e.failure,
              'failure',
              PhotoProcessingFailure.faceDetectionFailed,
            ),
          ),
        );
        expect(input.existsSync(), isFalse);
        expect(workRoot.listSync(), isEmpty);
      },
    );

    test(
      'a file that is not an image is "unreadable" and is deleted',
      () async {
        final input = inputFile([1, 2, 3]);
        final detector = FakeFaceBoxDetector();
        final processor = OnDevicePhotoProcessor(
          faceDetector: detector,
          plateDetector: FakePlateBoxDetector(),
          tempRoot: workRoot,
        );
        await expectLater(
          processor.process(input.path),
          throwsA(
            isA<PhotoProcessingException>().having(
              (e) => e.failure,
              'failure',
              PhotoProcessingFailure.unreadable,
            ),
          ),
        );
        expect(detector.paths, isEmpty);
        expect(input.existsSync(), isFalse);
      },
    );

    test('a missing file is "unreadable"', () async {
      final processor = OnDevicePhotoProcessor(
        faceDetector: FakeFaceBoxDetector(),
        plateDetector: FakePlateBoxDetector(),
        tempRoot: workRoot,
      );
      await expectLater(
        processor.process('${temp.path}/missing.jpg'),
        throwsA(
          isA<PhotoProcessingException>().having(
            (e) => e.failure,
            'failure',
            PhotoProcessingFailure.unreadable,
          ),
        ),
      );
    });
  });

  group('FakePhotoProcessor', () {
    test(
      'returns its result, records the path and deletes the input',
      () async {
        final temp = Directory.systemTemp.createTempSync('citylens_fake_');
        addTearDown(() => temp.deleteSync(recursive: true));
        final input = File('${temp.path}/a.jpg')..writeAsBytesSync([1]);
        final processor = FakePhotoProcessor();

        final jpeg = await processor.process(input.path);
        expect(jpeg, processor.result);
        expect(processor.processedPaths, [input.path]);
        expect(input.existsSync(), isFalse);

        processor.failNext = PhotoProcessingFailure.faceDetectionFailed;
        await expectLater(
          processor.process(input.path),
          throwsA(isA<PhotoProcessingException>()),
        );
        expect(await processor.process(input.path), processor.result);
      },
    );
  });
}
