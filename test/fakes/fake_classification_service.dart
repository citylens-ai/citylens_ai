import 'dart:async';
import 'dart:typed_data';

import 'package:citylens_ai/features/report/classification.dart';
import 'package:citylens_ai/features/report/classification_service.dart';
import 'package:citylens_ai/models/issue.dart';

/// [ClassificationService] for tests: returns [outcome] (no network).
class FakeClassificationService implements ClassificationService {
  FakeClassificationService({ClassificationOutcome? outcome})
    : outcome = outcome ?? confidentBrokenLight;

  /// A typical confident answer.
  static const confidentBrokenLight = ClassificationSuggestion(
    type: IssueType.brokenLight,
    severity: 4,
    confidence: 0.9,
    descriptionHe: 'פנס רחוב שבור ליד צומת',
    descriptionAr: 'ar: broken street light',
    descriptionEn: 'Broken street light near a junction',
  );

  /// What [classify] returns.
  ClassificationOutcome outcome;

  /// When set, [classify] waits for it (to test the "classifying" state or
  /// a timeout in the screen).
  Completer<void>? hold;

  /// Every photo [classify] got, in order.
  final List<Uint8List> photos = [];

  @override
  Future<ClassificationOutcome> classify(Uint8List jpeg) async {
    photos.add(jpeg);
    await hold?.future;
    return outcome;
  }
}
