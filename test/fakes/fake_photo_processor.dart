import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:citylens_ai/media/photo_processor.dart';

/// [PhotoProcessor] for tests (SF-2 report, SF-5 "after" photo).
/// No ML Kit, no image work: it returns [result] and keeps the same
/// contract as the real processor (the input file is always deleted).
///
/// ```dart
/// final processor = FakePhotoProcessor();
/// final jpeg = await processor.process('/tmp/photo.jpg');
/// expect(processor.processedPaths, ['/tmp/photo.jpg']);
/// ```
class FakePhotoProcessor implements PhotoProcessor {
  FakePhotoProcessor({Uint8List? result})
    : result = result ?? Uint8List.fromList(const [0xFF, 0xD8, 0xFF, 0xD9]);

  /// The bytes [process] returns (default: a tiny JPEG start/end marker).
  Uint8List result;

  /// Every path [process] was called with, in order.
  final List<String> processedPaths = [];

  /// When set, the next call throws this failure once (for error flows).
  PhotoProcessingFailure? failNext;

  /// When set, every call waits for it (to test a "processing..." state).
  Completer<void>? hold;

  @override
  Future<Uint8List> process(String inputPath) async {
    processedPaths.add(inputPath);
    try {
      await hold?.future;
      final failure = failNext;
      if (failure != null) {
        failNext = null;
        throw PhotoProcessingException(failure);
      }
      return result;
    } finally {
      // Same contract as the real processor: the input is always deleted.
      final file = File(inputPath);
      if (file.existsSync()) file.deleteSync();
    }
  }
}
