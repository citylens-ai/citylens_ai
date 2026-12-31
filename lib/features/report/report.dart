import '../../models/issue.dart';

/// A report that a resident sent (S-6, shown in S-7 My reports).
///
/// The stored fields follow the Report entity in the PRD data model
/// (section 11, figure 7). Every report belongs to exactly one issue.
class Report {
  const Report({
    required this.id,
    required this.userId,
    required this.issueId,
    required this.photoId,
    required this.type,
    required this.description,
    required this.createdAt,
    this.lat,
    this.lng,
    this.extraPhotoIds = const [],
    this.status = IssueStatus.received,
    this.waitingToSend = false,
  });

  /// Max length of a report description (PRD FR-5 and FR-31).
  /// Use this constant everywhere the limit matters (UI, validation, AI prompt).
  static const int maxDescriptionLength = 120;

  /// At most 3 photos in one report: the main one and two more.
  static const int maxPhotos = 3;
  static const int maxExtraPhotos = maxPhotos - 1;

  /// The type "other" says nothing about the issue, so the resident has to
  /// describe it. Checked only on the screens (S-6 and its edit mode): a
  /// report that already waits on the phone is sent as it is.
  static bool lacksDescription(IssueType? type, String description) =>
      type == IssueType.other && description.trim().isEmpty;

  /// The Firestore document id (reportId in the PRD).
  final String id;

  /// The resident who sent the report.
  final String userId;
  final String issueId;

  /// The main blurred photo of this report (a document in `photos`): the one
  /// the AI looked at.
  final String photoId;
  final IssueType type;

  /// The resident's own description (one language, as typed).
  final String description;
  final DateTime createdAt;

  /// Where the resident reported it. A merged report keeps its own place
  /// (SF-9). Null in reports sent before SF-9.
  final double? lat;
  final double? lng;

  /// The other photos of this report, in the resident's order. At most
  /// [maxExtraPhotos]; empty in reports with one photo (PRD 1.6, FR-73).
  final List<String> extraPhotoIds;

  /// Status of the issue this report belongs to. Display only: it is NOT
  /// stored in the report document, it is read from the linked issue.
  final IssueStatus status;

  /// True while the report is saved only on this device and not yet on the
  /// server (no connection). Display only: it is NOT stored.
  final bool waitingToSend;

  /// Team decision (08.12.2026): the resident may edit or delete a report
  /// only while it is "received". After that the crew is working on it.
  bool get isEditable => status == IssueStatus.received;

  /// Returns a copy with some fields changed. Only type and description can
  /// be edited: photo and location are fixed (the 30 m merge depends on them).
  Report copyWith({IssueType? type, String? description}) => Report(
    id: id,
    userId: userId,
    issueId: issueId,
    photoId: photoId,
    type: type ?? this.type,
    description: description ?? this.description,
    createdAt: createdAt,
    lat: lat,
    lng: lng,
    extraPhotoIds: extraPhotoIds,
    status: status,
    waitingToSend: waitingToSend,
  );
}
