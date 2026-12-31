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

/// True when [text], as one OCR line, gives a box to blur.
bool _isBlurred(String text) => findPlateBoxes([
  [
    for (final (i, word) in text.split(' ').indexed)
      if (word.isNotEmpty) _word(word, i * 45),
  ],
]).isNotEmpty;

void main() {
  group('one line of text', () {
    test('Israeli plates, with the separators OCR may read', () {
      for (final text in [
        '12-345-67',
        '123-45-678',
        '12.345.67',
        '12 345 67',
        '12:345:67',
        '12·345·67',
        '123–45–678', // en dash
        '123.45.678',
        ' 12-345-67 ',
        '1234567', // separators lost
        '12345678',
        '12-34567', // one separator lost
        '123-45678',
        '12345-67',
      ]) {
        expect(_isBlurred(text), isTrue, reason: text);
      }
    });

    test('Palestinian plates', () {
      for (final text in ['6-1234-56', '6.1234.56', '6-1234-A']) {
        expect(_isBlurred(text), isTrue, reason: text);
      }
    });

    // The last letter can be any letter, not only one that looks like a
    // digit (review of PR 46).
    test('Palestinian plates that end with any letter', () {
      for (final letter in 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'.split('')) {
        for (final text in [
          '6-1234-$letter',
          '6.1234.$letter',
          '6 1234 $letter',
          '6-1234 $letter',
          '6 1234-$letter',
          '61234$letter',
          '6-1234-${letter.toLowerCase()}',
        ]) {
          expect(_isBlurred(text), isTrue, reason: text);
        }
      }
    });

    test('Palestinian plates with a letter and one digit misread', () {
      for (final text in [
        'G-1234-C', // 6 read as G
        'E-1234-C', // 6 read as a letter that is not a look-alike
        'E 1234 C',
        '6-I234-C',
        '6-|234-C', // 1 read as a bar
        '6-12E4-C',
        '6.123n.H',
        '612E4H',
        '6-123-C', // one digit lost
      ]) {
        expect(_isBlurred(text), isTrue, reason: text);
      }
    });

    // Real ML Kit answers for drawn plates (Samsung SM-G611F, 23.12.2026).
    // The first rule (exact 7/8-digit layout) missed all of them.
    test('plates that the phone read with a mistake', () {
      for (final text in [
        '123-45-67D',
        '123-45-67B',
        '123-45-47n',
        'J123-45-678',
        '123-45-678|',
        '12-345+67',
        '123-45-67', // last digit lost
      ]) {
        expect(_isBlurred(text), isTrue, reason: text);
      }
    });

    test('other mistakes: glued "IL", dirt, two digits lost', () {
      for (final text in [
        'IL12-345-67',
        'IL 12-345-67',
        '*12-345-67',
        '12-345-6A',
        '3-45-678',
        '12-345-678',
      ]) {
        expect(_isBlurred(text), isTrue, reason: text);
      }
    });

    // Team decision 23.12.2026: when in doubt, blur (R-3).
    test('dates and phone numbers are blurred too', () {
      for (final text in [
        '13.12.2026',
        '13/12/26',
        'Tel 04-6123456',
        '050-1234567',
        '123456789',
      ]) {
        expect(_isBlurred(text), isTrue, reason: text);
      }
    });

    test('words and short numbers stay readable', () {
      for (final text in [
        '',
        '  -  ',
        'STOP',
        'GOOGLE',
        'BOSS DOG', // look-alike letters only
        '12345', // 5 digits, for example a street light pole
        'Pole 1234',
        'Pole 12345',
        '123 A', // a house number
        'A 12',
        'C',
        '08:30',
        '50 km',
      ]) {
        expect(_isBlurred(text), isFalse, reason: text);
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

    // The boxes are the real ML Kit boxes from the phone.
    test('a two-line plate gives one box around both rows', () {
      for (final (rows, box) in [
        (
          [
            const OcrWord('123', FaceBox(572, 488, 134, 42)),
            const OcrWord('45-678', FaceBox(591, 529, 125, 44)),
          ],
          [572, 488, 144, 85],
        ),
        (
          // At an angle: the boxes overlap.
          [
            const OcrWord('123', FaceBox(614, 488, 73, 47)),
            const OcrWord('45-678', FaceBox(577, 516, 125, 71)),
          ],
          [577, 488, 125, 99],
        ),
        (
          [
            const OcrWord('12-345', FaceBox(576, 490, 140, 39)),
            const OcrWord('67', FaceBox(623, 534, 48, 33)),
          ],
          [576, 490, 140, 77],
        ),
      ]) {
        // The order of the OCR lines must not matter.
        for (final order in [rows, rows.reversed]) {
          final found = findPlateBoxes([
            for (final row in order) [row],
          ]);
          expect(found, hasLength(1), reason: rows.first.text);
          final b = found.single;
          expect([b.left, b.top, b.width, b.height], box);
        }
      }
    });

    test('a plate with a last letter, split into two lines', () {
      for (final (top, bottom) in [
        ('6-1234', 'C'),
        ('6', '1234-C'),
        ('6-12', '34-H'),
        ('E', '1234-C'), // the digit 6 misread
      ]) {
        final stacked = findPlateBoxes([
          [_word(top, 100)],
          [_word(bottom, 105, top: 32)],
        ]);
        expect(stacked, hasLength(1), reason: '$top / $bottom');
        // The box covers both rows.
        expect(stacked.single.top, 10);
        expect(stacked.single.height, 42);

        final beside = findPlateBoxes([
          [_word(top, 100)],
          [_word(bottom, 150)],
        ]);
        expect(beside, hasLength(1), reason: '$top | $bottom');
      }
    });

    test('a plate that OCR split into two lines side by side', () {
      final boxes = findPlateBoxes([
        [_word('123', 100, width: 40)],
        [_word('45-678', 150, width: 70)],
      ]);
      expect(boxes, hasLength(1));
      expect([boxes.single.left, boxes.single.width], [100, 120]);
    });

    test('short numbers that are far apart are not joined', () {
      expect(
        findPlateBoxes([
          [_word('1234', 0)],
          [_word('5678', 0, top: 60)], // two text heights below
          [_word('4321', 200)], // far to the right
        ]),
        isEmpty,
      );
    });

    test('with 6 digits the box is wider, for the digits OCR lost', () {
      final box = findPlateBoxes([
        [_word('23-45-67', 100, width: 60)],
        [_word('123456', 5, top: 200, width: 60)], // stops at the image edge
      ]);
      expect([box[0].left, box[0].width], [90, 80]);
      expect([box[1].left, box[1].width], [0, 75]);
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

    test('drive mode (SF-12): blurred at 1920, saved at 960', () async {
      final photo = noisyImage(2400, 1350);
      final file = File('${temp.path}/drive.jpg')
        ..writeAsBytesSync(img.encodeJpg(photo, quality: 95));
      // In pixels of the 1920 image; half of that in the result.
      final plates = FakePlateBoxDetector(
        plates: const [FaceBox(800, 600, 200, 60)],
      );
      final faces = FakeFaceBoxDetector();
      final jpeg = await OnDevicePhotoProcessor(
        faceDetector: faces,
        plateDetector: plates,
        tempRoot: workRoot,
        blurLongSide: 1920,
        savedLongSide: 960,
      ).process(file.path);

      expect(faces.seenImage!.width, 1920);
      final out = img.decodeJpg(jpeg)!;
      expect((out.width, out.height), (960, 540));
      final sharp = variance(out, 100, 100, 20);
      expect(variance(out, 435, 303, 20), lessThan(sharp / 4));
      expect(file.existsSync(), isFalse);
      expect(workRoot.listSync(), isEmpty);
    });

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
