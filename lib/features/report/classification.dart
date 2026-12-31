// The result of classifying a report photo, and the on-device parser that
// checks the AI answer (PRD section 11, "התנהגות ה-AI: סיווג תמונה").
//
// Pure Dart: no Firebase, so every rule here is unit tested.

import 'dart:convert';

import '../../models/issue.dart';
import 'report.dart';

/// What S-6 does with a suggestion, by confidence (PRD section 11):
enum SuggestionLevel {
  /// 0.75 or more: type and description are filled in.
  confident,

  /// 0.5 to 0.75: filled in, with "?" and the type list open.
  unsure,

  /// Below 0.5: the resident chooses the type by hand.
  manual,
}

/// The three possible results of a classification.
///
/// `sealed` means these are ALL the subclasses: a `switch` over a
/// ClassificationOutcome must handle each one, and the compiler checks it.
sealed class ClassificationOutcome {
  const ClassificationOutcome();

  /// True when the AI did not classify the photo, so the issue is saved as
  /// "ממתין לסיווג" with the default severity (PRD 1.4, US-1).
  bool get classificationPending;
}

/// The AI found an issue and the answer passed every check.
final class ClassificationSuggestion extends ClassificationOutcome {
  const ClassificationSuggestion({
    required this.type,
    required this.severity,
    required this.confidence,
    required this.descriptionHe,
    required this.descriptionAr,
    this.descriptionEn,
  });

  final IssueType type;

  /// 1 to 5.
  final int severity;

  /// 0.0 to 1.0.
  final double confidence;

  /// At most 120 characters each.
  final String descriptionHe;
  final String descriptionAr;
  final String? descriptionEn;

  SuggestionLevel get level => confidence >= 0.75
      ? SuggestionLevel.confident
      : confidence >= 0.5
      ? SuggestionLevel.unsure
      : SuggestionLevel.manual;

  /// The description in the app language ('he', 'ar' or 'en'); English
  /// falls back to Hebrew (team decision 08.12.2026).
  String descriptionFor(String languageCode) => switch (languageCode) {
    'ar' => descriptionAr,
    'en' => descriptionEn ?? descriptionHe,
    _ => descriptionHe,
  };

  // Even with low confidence the AI did classify (type and severity come
  // from it), so the issue is not "pending"; the resident just chooses.
  @override
  bool get classificationPending => false;
}

/// No issue in the photo: the AI said so, or its answer was invalid twice
/// (an invalid answer counts as "no issue found", PRD section 11).
final class NoIssueFound extends ClassificationOutcome {
  const NoIssueFound({this.invalidAnswer = false});

  /// True when the AI's answers were not valid (for logs and tests).
  final bool invalidAnswer;

  @override
  bool get classificationPending => true;
}

/// Why there is no AI answer.
enum UnavailableReason {
  /// No answer within 10 seconds (also: no internet).
  timeout,

  /// The service refused or failed (App Check, server error).
  error,

  /// The free quota of the AI is used up. Asking again does not help now.
  quota,
}

/// The AI could not be reached in time: manual choice (US-1).
final class ClassificationUnavailable extends ClassificationOutcome {
  const ClassificationUnavailable(this.reason, [this.cause]);

  final UnavailableReason reason;

  /// The original error, for logs only.
  final Object? cause;

  @override
  bool get classificationPending => true;
}

/// Parses and checks the AI's JSON answer. Returns null when the answer is
/// not valid: not JSON, a missing field, a type outside the closed list,
/// severity outside 1..5, confidence outside 0..1, or an empty description.
/// Descriptions longer than 120 characters are shortened, not rejected.
ClassificationOutcome? parseClassification(String text) {
  final Object? json;
  try {
    json = jsonDecode(_stripCodeFence(text));
  } on FormatException {
    return null;
  }
  if (json is! Map<String, Object?>) return null;

  final issueFound = json['issueFound'];
  if (issueFound is! bool) return null;
  if (!issueFound) return const NoIssueFound();

  final type = IssueType.fromCode(json['type']);
  final severity = _wholeNumber(json['severity']);
  final confidence = json['confidence'];
  final descriptionHe = _description(json['descriptionHe']);
  final descriptionAr = _description(json['descriptionAr']);
  if (type == null ||
      severity == null ||
      severity < 1 ||
      severity > 5 ||
      confidence is! num ||
      confidence < 0 ||
      confidence > 1 ||
      descriptionHe == null ||
      descriptionAr == null) {
    return null;
  }

  return ClassificationSuggestion(
    type: type,
    severity: severity,
    confidence: confidence.toDouble(),
    descriptionHe: descriptionHe,
    descriptionAr: descriptionAr,
    // Optional: a missing, empty or wrong value is simply left out.
    descriptionEn: _description(json['descriptionEn']),
  );
}

/// The model sometimes wraps JSON in a ```json ... ``` block.
String _stripCodeFence(String text) {
  final trimmed = text.trim();
  if (!trimmed.startsWith('```')) return trimmed;
  final firstLineEnd = trimmed.indexOf('\n');
  final end = trimmed.lastIndexOf('```');
  if (firstLineEnd < 0 || end <= firstLineEnd) return trimmed;
  return trimmed.substring(firstLineEnd + 1, end).trim();
}

/// An int, or a double with no fraction (4.0), else null.
int? _wholeNumber(Object? value) => switch (value) {
  final int v => v,
  final double v when v == v.roundToDouble() => v.toInt(),
  _ => null,
};

/// A non-empty description of at most 120 characters, else null.
String? _description(Object? value) {
  if (value is! String) return null;
  final text = value.trim();
  if (text.isEmpty) return null;
  return shortenDescription(text);
}

/// Shortens [text] to at most [max] characters, at a word break when
/// possible, ending with "…".
String shortenDescription(
  String text, {
  int max = Report.maxDescriptionLength,
}) {
  if (text.length <= max) return text;
  var cut = text.substring(0, max - 1);
  final lastSpace = cut.lastIndexOf(' ');
  if (lastSpace > max ~/ 2) cut = cut.substring(0, lastSpace);
  return '${cut.trimRight()}…';
}
