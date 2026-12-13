// FR-23: license plates are blurred on the device before any save or AI
// call (SF-2, also SF-5 "after" photos). No ML Kit here: the OCR result is
// given by a fake.
import 'dart:io';

import 'package:citylens_ai/media/image_ops.dart';
import 'package:citylens_ai/media/on_device_photo_processor.dart';
import 'package:citylens_ai/media/photo_processor.dart';
import 'package:citylens_ai/media/plate_text.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'photo_processing_test.dart'
    show FakeFaceBoxDetector, FakePlateBoxDetector, noisyImage, variance;

OcrWord _word(String text, double left, {double top = 10, double width = 40}) =>
    OcrWord(text, FaceBox(left, top, width, 20));

void main() {
  group('isPlateText', () {
    test('Israeli plates, with the separators OCR may read', () {
      for (final text in [
        '12-345-67',
        '123-45-678',
        '12.345.67',
        '12 345 67',
        '12:345:67',
        '12·345·67',
        '123.45.678',
        ' 12-345-67 ',
        '1234567', // separators lost
        '12345678',
        '12-34567', // one separator lost
        '123-45678',
        '12345-67',
      ]) {
        expect(isPlateText(text), isTrue, reason: text);
      }
    });

    test('not plates', () {
      for (final text in [
        '', '  -  ',
        '123456', // 6 digits
        '123456789', // 9 digits
        '12-345-678', // 2-3-3
        '1-2-3-4-5-6-7',
        '13.12.2026', // a date: 2-2-4
        '2026-12-13', // 4-2-2
        '1.12.2026', // 1-2-4
        '13/12/26', // "/" is not a plate separator
        'IL 12-345-67', // letters: the plate part is found by the line rule
        'Tel 04-6123456',
        '050-1234567', // a mobile phone: 10 digits
        '*2345678',
        '12-345-6A',
      ]) {
        expect(isPlateText(text), isFalse, reason: text);
      }
    });
  });

  group('findPlateBoxes', () {
    test('the "IL" strip is not part of the box', () {
      final boxes = findPlateBoxes([
        [_word('IL', 0, width: 15), _word('12-345-67', 20, width: 90)],
      ]);
      expect(boxes, hasLength(1));
      expect(boxes.single.left, 20);
      expect(boxes.single.width, 90);
    });

    test('a plate split into three words gives one box around all', () {
      final boxes = findPlateBoxes([
        [
          _word('12', 100, width: 20),
          _word('345', 125, width: 30, top: 12),
          _word('67', 160, width: 20),
        ],
      ]);
      expect(boxes, hasLength(1));
      final box = boxes.single;
      expect([box.left, box.top, box.width, box.height], [100, 10, 80, 22]);
    });

    test('two plates on one line, plates on two lines', () {
      final boxes = findPlateBoxes([
        [
          _word('car', 0),
          _word('12-345-67', 50),
          _word('and', 100),
          _word('123-45-678', 150),
        ],
        [_word('98.765.43', 0, top: 60)],
      ]);
      expect(boxes.map((b) => b.left), [50, 150, 0]);
    });

    test('dates, phone numbers and words are left alone', () {
      expect(
        findPlateBoxes([
          [_word('Open', 0), _word('13.12.2026', 50)],
          [_word('Call', 0), _word('050-1234567', 50)],
          [_word('STOP', 0)],
          [],
        ]),
        isEmpty,
      );
    });
  });

  group('blurPlates', () {
    test('grows the box by 20% on each side, and not more', () {
      final image = noisyImage(400, 300);
      final before = image.clone();
      // Plate 100x40 at (150, 130): grown 20 px left/right, 8 px up/down.
      blurPlates(image, const [FaceBox(150, 130, 100, 40)]);

      bool changed(int x, int y) =>
          image.getPixel(x, y) != before.getPixel(x, y);
      expect(
        variance(image, 180, 135, 30),
        lessThan(variance(before, 180, 135, 30) / 4),
      );
      expect(changed(135, 150), isTrue); // inside the 20 px margin
      expect(changed(125, 150), isFalse); // outside it
      expect(changed(200, 124), isTrue); // inside the 8 px margin above
      expect(changed(200, 118), isFalse);
    });
  });

  group('OnDevicePhotoProcessor with plates', () {
    late Directory temp;
    late Directory workRoot;

    setUp(() {
      temp = Directory.systemTemp.createTempSync('plate_test_');
      workRoot = Directory('${temp.path}/work')..createSync();
    });
    tearDown(() => temp.deleteSync(recursive: true));

    File input() =>
        File('${temp.path}/in.jpg')
          ..writeAsBytesSync(img.encodeJpg(noisyImage(1000, 800), quality: 95));

    test(
      'the plate is blurred in the saved photo; faces still blurred too',
      () async {
        const plate = FaceBox(400, 500, 200, 60);
        const face = FaceBox(100, 100, 120, 120);
        final plates = FakePlateBoxDetector(plates: const [plate]);
        final faces = FakeFaceBoxDetector(faces: const [face]);
        final jpeg = await OnDevicePhotoProcessor(
          faceDetector: faces,
          plateDetector: plates,
          tempRoot: workRoot,
        ).process(input().path);

        final out = img.decodeJpg(jpeg)!;
        final sharp = variance(noisyImage(1000, 800), 450, 510, 40);
        expect(variance(out, 450, 510, 40), lessThan(sharp / 4)); // the plate
        expect(variance(out, 130, 130, 40), lessThan(sharp / 4)); // the face
        expect(variance(out, 700, 200, 40), greaterThan(sharp / 4)); // the rest
        // Both detectors read the same upright copy.
        expect(plates.paths, hasLength(1));
        expect(plates.paths.single, faces.paths.single);
      },
    );

    test('fails closed when text recognition fails: nothing returned, the '
        'input and the temp copy are deleted', () async {
      final file = input();
      await expectLater(
        OnDevicePhotoProcessor(
          faceDetector: FakeFaceBoxDetector(),
          plateDetector: FakePlateBoxDetector(error: StateError('no OCR')),
          tempRoot: workRoot,
        ).process(file.path),
        throwsA(
          isA<PhotoProcessingException>().having(
            (e) => e.failure,
            'failure',
            PhotoProcessingFailure.textDetectionFailed,
          ),
        ),
      );
      expect(file.existsSync(), isFalse);
      expect(workRoot.listSync(), isEmpty);
    });

    test('both detectors fail: the face failure is reported', () async {
      await expectLater(
        OnDevicePhotoProcessor(
          faceDetector: FakeFaceBoxDetector(error: StateError('no faces')),
          plateDetector: FakePlateBoxDetector(error: StateError('no OCR')),
          tempRoot: workRoot,
        ).process(input().path),
        throwsA(
          isA<PhotoProcessingException>().having(
            (e) => e.failure,
            'failure',
            PhotoProcessingFailure.faceDetectionFailed,
          ),
        ),
      );
    });
  });
}
