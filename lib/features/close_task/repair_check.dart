import 'dart:convert';

/// What the AI says about a repair (SF-24, FR-36). [code] is the value in
/// Firestore and in the answer of the AI.
enum RepairResult {
  fixed('fixed'),
  notFixed('not_fixed'),
  unsure('unsure');

  const RepairResult(this.code);

  final String code;

  static RepairResult? fromCode(Object? code) {
    for (final result in values) {
      if (result.code == code) return result;
    }
    return null;
  }
}

/// Why a task was closed although the AI did not say "fixed" (the list of
/// FR-36). No free text: it could hold personal data.
enum CloseReason {
  notVisible('not_visible'),
  temporary('temporary'),
  wrongOriginal('wrong_original'),
  other('other'),

  /// Not a choice of the crew. The answer is about an earlier "after" photo;
  /// the photo of the closure was not checked (FR-91).
  newPhotoUnchecked('new_photo_unchecked');

  const CloseReason(this.code);

  final String code;

  /// What the crew can choose from.
  static const choices = [notVisible, temporary, wrongOriginal, other];

  static CloseReason? fromCode(Object? code) {
    for (final reason in values) {
      if (reason.code == code) return reason;
    }
    return null;
  }
}

/// The answer of the AI, and the reason when the crew closed the task against
/// it. Saved in the closure, which residents cannot read.
class RepairCheck {
  const RepairCheck({required this.result, this.confidence, this.reason});

  final RepairResult result;

  /// 0 to 1. Null when the answer could not be read.
  final double? confidence;
  final CloseReason? reason;

  RepairCheck because(CloseReason reason) =>
      RepairCheck(result: result, confidence: confidence, reason: reason);
}

/// Below this the answer counts as "not sure" (PRD section 11).
const double minRepairConfidence = 0.6;

/// The answer of the model. One that does not have the agreed form counts as
/// "not sure" (PRD section 11), and the model is not asked again.
RepairCheck parseRepairAnswer(String? text) {
  const unreadable = RepairCheck(result: RepairResult.unsure);
  try {
    final json = jsonDecode(text ?? '');
    if (json is! Map) return unreadable;
    final result = RepairResult.fromCode(json['result']);
    final confidence = json['confidence'];
    if (result == null ||
        confidence is! num ||
        !(confidence >= 0 && confidence <= 1)) {
      return unreadable;
    }
    return RepairCheck(
      result: confidence < minRepairConfidence ? RepairResult.unsure : result,
      confidence: confidence.toDouble(),
    );
  } on FormatException {
    return unreadable;
  }
}
