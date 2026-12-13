import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import 'image_ops.dart';
import 'plate_text.dart';

/// Finds license plates in an image file. A small interface around ML Kit,
/// so the photo pipeline can be tested on a computer with a fake detector.
abstract class PlateBoxDetector {
  /// The plate rectangles in pixels of the image at [imagePath].
  /// The image must be upright and without an EXIF orientation tag.
  Future<List<FaceBox>> detect(String imagePath);

  /// Frees native resources.
  Future<void> close();
}

/// [PlateBoxDetector] with ML Kit text recognition (Latin script: plates
/// are digits) and the plate rules in plate_text.dart. Runs fully on the
/// device. Android and iOS only.
class MlKitPlateBoxDetector implements PlateBoxDetector {
  MlKitPlateBoxDetector()
    : _recognizer = TextRecognizer(script: TextRecognitionScript.latin);

  final TextRecognizer _recognizer;

  @override
  Future<List<FaceBox>> detect(String imagePath) async {
    final text = await _recognizer.processImage(
      InputImage.fromFilePath(imagePath),
    );
    return findPlateBoxes([
      for (final block in text.blocks)
        for (final line in block.lines)
          [
            for (final element in line.elements)
              OcrWord(
                element.text,
                FaceBox(
                  element.boundingBox.left,
                  element.boundingBox.top,
                  element.boundingBox.width,
                  element.boundingBox.height,
                ),
              ),
          ],
    ]);
  }

  @override
  Future<void> close() => _recognizer.close();
}
