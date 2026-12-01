import 'issue.dart';

/// A report that a resident sent (shown in S-7 My reports).
class Report {
  const Report({
    required this.id,
    required this.type,
    required this.date,
    required this.status,
  });

  final String id;
  final IssueType type;
  final DateTime date;

  /// Status of the issue this report belongs to.
  final IssueStatus status;
}
