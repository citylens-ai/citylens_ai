import 'dart:typed_data';

/// What a photo shows (PRD section 11, Photo entity).
/// [code] is the value stored in Firestore.
enum PhotoKind {
  report('report'),
  detection('detection'),
  after('after'),
  escalation('escalation');

  const PhotoKind(this.code);

  final String code;

  /// The kind for a stored [code], or null when the code is unknown.
  static PhotoKind? fromCode(Object? code) {
    for (final kind in values) {
      if (kind.code == code) return kind;
    }
    return null;
  }
}

/// One blurred, compressed photo, stored as its own Firestore document in
/// `photos` (PRD section 11, "שמירת תמונות"). Issues and reports keep only
/// the photo id, so lists load fast without loading images.
class Photo {
  const Photo({
    required this.id,
    required this.issueId,
    required this.takenBy,
    required this.kind,
    required this.takenAt,
    required this.jpeg,
    this.reportId,
  });

  /// Longest side of a stored photo, in pixels.
  static const int maxLongSide = 1280;

  /// Size we aim for when compressing.
  static const int targetBytes = 300 * 1024;

  /// The same for the other photos of a report (FR-73), to save storage.
  static const int extraLongSide = 1024;
  static const int extraTargetBytes = 200 * 1024;

  /// Hard limit: a Firestore document is at most 1 MiB.
  static const int maxBytes = 900 * 1024;

  /// The Firestore document id (photoId in the PRD).
  final String id;
  final String issueId;

  /// The user id of whoever took the photo.
  final String takenBy;
  final PhotoKind kind;
  final DateTime takenAt;

  /// The JPEG bytes, always blurred (FR-23). Never the original photo.
  final Uint8List jpeg;

  /// The report this photo was sent with (SF-9): the photo of a merged
  /// report is not the photo of the issue. Null in older photos and in
  /// photos of other kinds.
  final String? reportId;
}
