import 'issue.dart';

/// A possible issue that the AI found in a drive-mode photo.
/// The crew approves it (it becomes an Issue) or rejects it.
class Detection {
  const Detection({
    required this.id,
    required this.type,
    required this.severity,
    required this.place,
    required this.confidence,
  });

  final String id;
  final IssueType type;
  final int severity;
  final String place;

  /// AI confidence, 0.0 to 1.0.
  final double confidence;
}
