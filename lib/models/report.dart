import 'issue.dart';

/// A report that a resident sent (shown in S-7 My reports).
class Report {
  const Report({
    required this.id,
    required this.type,
    required this.date,
    required this.status,
    required this.description,
  });

  /// Max length of a report description (PRD FR-5 and FR-31).
  /// Use this constant everywhere the limit matters (UI, validation, AI prompt).
  static const int maxDescriptionLength = 120;

  final String id;
  final IssueType type;
  final DateTime date;

  /// Status of the issue this report belongs to.
  final IssueStatus status;

  /// The resident's own description (one language, as typed).
  final String description;

  /// Team decision (08.12.2026): the resident may edit or delete a report
  /// only while it is "received". After that the crew is working on it.
  bool get isEditable => status == IssueStatus.received;

  /// Returns a copy with some fields changed. Only type and description can
  /// be edited: photo and location are fixed (the 30 m merge depends on them).
  Report copyWith({IssueType? type, String? description}) => Report(
    id: id,
    type: type ?? this.type,
    date: date,
    status: status,
    description: description ?? this.description,
  );
}
