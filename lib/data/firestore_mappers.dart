// Converts models to Firestore maps and back.
//
// The models stay plain Dart (no Firestore import), so they are easy to use
// in widgets and tests. Only this file knows the Firestore field names and
// types. The field names are the ones in the PRD data model (section 11).
//
// The document id is not stored as a field: it is the id of the document.
// Display-only fields (Issue.place, Report.status) are never written.

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/issue.dart';
import '../features/close_task/repair_check.dart';
import '../features/close_task/issue_closure.dart';
import '../models/photo.dart';
import '../features/report/report.dart';
import '../features/task_problems/task_problem.dart';

/// Firestore collection names.
abstract final class Collections {
  static const String users = 'users';
  static const String issues = 'issues';
  static const String reports = 'reports';
  static const String photos = 'photos';

  /// One document per closed issue; the document id is the issue id (SF-5).
  static const String issueClosures = 'issueClosures';

  /// Under each issue: one document per counted resident (SF-9). The
  /// document id is the user id, so nobody is counted twice.
  static const String reporters = 'reporters';

  /// Under each user: the issues marked "I see it too" (SF-22). The document
  /// id is the issue id.
  static const String seenIssues = 'seenIssues';

  /// One document per issue type and geohash cell (SF-9), see
  /// [mergeGuardId]. It makes two reports sent at once see each other.
  static const String mergeGuards = 'mergeGuards';

  /// One document per cell that a drive passed (SF-15). The document id is
  /// the geohash of the cell.
  static const String coverageCells = 'coverageCells';

  /// The last problem of each task (SF-8). The document id is the issue id.
  static const String taskProblems = 'taskProblems';
}

// ---------------------------------------------------------------- Issue

// `'key': ?value` is a null-aware map entry (Dart 3.8): when value is null,
// the key is left out of the map, so optional fields are not written at all.
Map<String, Object?> issueToFirestore(Issue issue) => {
  'type': issue.type.code,
  'severity': issue.severity,
  'status': issue.status.code,
  'lat': issue.lat,
  'lng': issue.lng,
  'geohash': issue.geohash,
  'priorityScore': issue.priorityScore,
  'reportersCount': issue.reportersCount,
  'isUrgent': issue.isUrgent,
  'createdAt': Timestamp.fromDate(issue.createdAt),
  'descriptionHe': issue.descriptionHe,
  'descriptionAr': issue.descriptionAr,
  'descriptionEn': ?issue.descriptionEn,
  'photoId': ?issue.photoId,
  'classificationPending': issue.classificationPending,
  // The PRD stores the two boosts as 0 or 1 (they are used in the formula).
  'nearSensitivePlace': issue.nearSensitivePlace ? 1 : 0,
  'rainTomorrow': issue.rainTomorrow ? 1 : 0,
  'closedAt': ?_timestampOrNull(issue.closedAt),
  'verificationResult': ?issue.verificationResult,
  'verificationConfidence': ?issue.verificationConfidence,
  'closeReason': ?issue.closeReason,
  if (issue.noRepair) 'noRepair': true,
  'escalationReason': ?issue.escalationReason,
  'escalatedAt': ?_timestampOrNull(issue.escalatedAt),
};

Issue issueFromFirestore(String id, Map<String, Object?> data) {
  final reader = _Reader('issues/$id', data);
  return Issue(
    id: id,
    type: reader.parsed('type', IssueType.fromCode),
    severity: reader.integer('severity'),
    status: reader.parsed('status', IssueStatus.fromCode),
    lat: reader.decimal('lat'),
    lng: reader.decimal('lng'),
    geohash: reader.string('geohash'),
    priorityScore: reader.integer('priorityScore'),
    reportersCount: reader.integer('reportersCount'),
    isUrgent: reader.optionalBool('isUrgent') ?? false,
    createdAt: reader.dateTime('createdAt'),
    descriptionHe: reader.string('descriptionHe'),
    descriptionAr: reader.string('descriptionAr'),
    descriptionEn: reader.optionalString('descriptionEn'),
    photoId: reader.optionalString('photoId'),
    classificationPending:
        reader.optionalBool('classificationPending') ?? false,
    nearSensitivePlace:
        (reader.optionalInteger('nearSensitivePlace') ?? 0) == 1,
    rainTomorrow: (reader.optionalInteger('rainTomorrow') ?? 0) == 1,
    closedAt: reader.optionalDateTime('closedAt'),
    verificationResult: reader.optionalString('verificationResult'),
    verificationConfidence: reader.optionalDecimal('verificationConfidence'),
    closeReason: reader.optionalString('closeReason'),
    noRepair: reader.optionalBool('noRepair') ?? false,
    escalationReason: reader.optionalString('escalationReason'),
    escalatedAt: reader.optionalDateTime('escalatedAt'),
  );
}

/// The issue fields that change when a crew member closes it (FR-21).
/// [closedAt] is a [Timestamp] or `FieldValue.serverTimestamp()`: the
/// security rules require the server time. Residents read the issue, so it
/// always says "not verified": the AI check (SF-24) is in the closure.
Map<String, Object?> issueCloseFields({required Object closedAt}) => {
  'status': IssueStatus.fixed.code,
  'closedAt': closedAt,
  'verificationResult': VerificationResults.notVerified,
};

/// The issue fields that change when a manager closes it without a repair
/// (SF-8, FR-60). Apps that do not know "noRepair" show it as fixed.
Map<String, Object?> issueNoRepairFields({required Object closedAt}) => {
  'status': IssueStatus.fixed.code,
  'closedAt': closedAt,
  'noRepair': true,
};

/// The update that marks an issue urgent or cancels it (SF-6, FR-25). The
/// security rules allow a manager to change only this field.
Map<String, Object?> issueUrgentFields({required bool urgent}) => {
  'isUrgent': urgent,
};

/// The update that plans an issue, or takes it back to "received" (SF-17,
/// FR-68). The security rules allow a manager to change only this field.
Map<String, Object?> issuePlannedFields({required bool planned}) => {
  'status': (planned ? IssueStatus.planned : IssueStatus.received).code,
};

// ---------------------------------------------------------------- IssueClosure

Map<String, Object?> issueClosureToFirestore(IssueClosure closure) => {
  'issueId': closure.issueId,
  'closedBy': closure.closedBy,
  'closedAt': Timestamp.fromDate(closure.closedAt),
  if (closure.check case final check?) ...{
    'verificationResult': check.result.code,
    'verificationConfidence': ?check.confidence,
    'closeReason': ?check.reason?.code,
  },
};

IssueClosure issueClosureFromFirestore(String id, Map<String, Object?> data) {
  final reader = _Reader('issueClosures/$id', data);
  return IssueClosure(
    issueId: reader.string('issueId'),
    closedBy: reader.string('closedBy'),
    closedAt: reader.dateTime('closedAt'),
    check: switch (RepairResult.fromCode(data['verificationResult'])) {
      final result? => RepairCheck(
        result: result,
        confidence: reader.optionalDecimal('verificationConfidence'),
        reason: CloseReason.fromCode(data['closeReason']),
      ),
      null => null,
    },
  );
}

// ---------------------------------------------------------------- Report

Map<String, Object?> reportToFirestore(Report report) => {
  'userId': report.userId,
  'issueId': report.issueId,
  'photoId': report.photoId,
  'type': report.type.code,
  'description': report.description,
  'lat': ?report.lat,
  'lng': ?report.lng,
  // Only when there are more photos: a report with one looks as before.
  if (report.extraPhotoIds.isNotEmpty) 'extraPhotoIds': report.extraPhotoIds,
  'createdAt': Timestamp.fromDate(report.createdAt),
};

/// [status] comes from the linked issue and [waitingToSend] from the
/// snapshot metadata (neither is stored in the report).
Report reportFromFirestore(
  String id,
  Map<String, Object?> data, {
  IssueStatus status = IssueStatus.received,
  bool waitingToSend = false,
}) {
  final reader = _Reader('reports/$id', data);
  return Report(
    id: id,
    userId: reader.string('userId'),
    issueId: reader.string('issueId'),
    photoId: reader.string('photoId'),
    type: reader.parsed('type', IssueType.fromCode),
    description: reader.string('description'),
    lat: reader.optionalDecimal('lat'),
    lng: reader.optionalDecimal('lng'),
    extraPhotoIds: extraPhotoIdsOf(data),
    createdAt: reader.dateTime('createdAt'),
    status: status,
    waitingToSend: waitingToSend,
  );
}

/// The other photos of a report document (FR-73); empty when it has one photo.
List<String> extraPhotoIdsOf(Map<String, Object?> report) => [
  if (report['extraPhotoIds'] case final List<Object?> ids)
    ...ids.whereType<String>(),
];

// ---------------------------------------------------------------- Photo

Map<String, Object?> photoToFirestore(Photo photo) => {
  'issueId': photo.issueId,
  'takenBy': photo.takenBy,
  'kind': photo.kind.code,
  'takenAt': Timestamp.fromDate(photo.takenAt),
  // Blob = a Firestore Bytes field (binary, not Base64 text).
  'jpeg': Blob(photo.jpeg),
  'reportId': ?photo.reportId,
};

Photo photoFromFirestore(String id, Map<String, Object?> data) {
  final reader = _Reader('photos/$id', data);
  final jpeg = data['jpeg'];
  if (jpeg is! Blob) throw reader.error('jpeg', 'Bytes');
  return Photo(
    id: id,
    issueId: reader.string('issueId'),
    takenBy: reader.string('takenBy'),
    kind: reader.parsed('kind', PhotoKind.fromCode),
    takenAt: reader.dateTime('takenAt'),
    jpeg: jpeg.bytes,
    reportId: reader.optionalString('reportId'),
  );
}

// ---------------------------------------------------------------- Merge (SF-9)

/// The document id of the guard of [type] in the geohash cell [cell].
String mergeGuardId(IssueType type, String cell) => '${type.code}_$cell';

/// [updatedAt] and [createdAt] below are `FieldValue.serverTimestamp()`: the
/// security rules require the server time.
Map<String, Object?> mergeGuardToFirestore({
  required IssueType type,
  required String cell,
  required String issueId,
  required Object updatedAt,
}) => {
  'type': type.code,
  'geohash7': cell,
  'issueId': issueId,
  'updatedAt': updatedAt,
};

Map<String, Object?> issueReporterToFirestore({
  required String reportId,
  required Object createdAt,
}) => {'reportId': reportId, 'createdAt': createdAt};

// ---------------------------------------------------------------- TaskProblem

/// A new problem always waits for a decision. [reportedAt] is
/// `FieldValue.serverTimestamp()`: the security rules require it.
Map<String, Object?> newTaskProblemToFirestore({
  required String issueId,
  required ProblemReason reason,
  required String reportedBy,
  required Object reportedAt,
  String? text,
  String? photoId,
}) => {
  'issueId': issueId,
  'state': ProblemState.waiting.code,
  'reason': reason.code,
  'text': ?text,
  'photoId': ?photoId,
  'reportedBy': reportedBy,
  'reportedAt': reportedAt,
};

TaskProblem taskProblemFromFirestore(String id, Map<String, Object?> data) {
  final reader = _Reader('taskProblems/$id', data);
  return TaskProblem(
    issueId: id,
    state: reader.parsed('state', ProblemState.fromCode),
    reason: reader.parsed('reason', ProblemReason.fromCode),
    text: reader.optionalString('text'),
    photoId: reader.optionalString('photoId'),
    reportedBy: reader.string('reportedBy'),
    reportedAt: reader.dateTime('reportedAt'),
    postponedUntil: reader.optionalDateTime('postponedUntil'),
  );
}

// ---------------------------------------------------------------- helpers

Timestamp? _timestampOrNull(DateTime? value) =>
    value == null ? null : Timestamp.fromDate(value);

/// Reads typed fields from a document and throws a clear [FormatException]
/// when a required field is missing or has the wrong type.
class _Reader {
  _Reader(this.path, this.data);

  final String path;
  final Map<String, Object?> data;

  FormatException error(String field, String expected) => FormatException(
    '$path: field "$field" should be $expected, got ${data[field]}',
  );

  String string(String field) =>
      optionalString(field) ?? (throw error(field, 'a string'));

  String? optionalString(String field) => switch (data[field]) {
    null => null,
    final String value => value,
    _ => throw error(field, 'a string'),
  };

  int integer(String field) =>
      optionalInteger(field) ?? (throw error(field, 'an integer'));

  int? optionalInteger(String field) => switch (data[field]) {
    null => null,
    final int value => value,
    _ => throw error(field, 'an integer'),
  };

  // Firestore may return a whole number (for example 32.0) as an int, so
  // decimals accept any number.
  double decimal(String field) =>
      optionalDecimal(field) ?? (throw error(field, 'a number'));

  double? optionalDecimal(String field) => switch (data[field]) {
    null => null,
    final num value => value.toDouble(),
    _ => throw error(field, 'a number'),
  };

  bool? optionalBool(String field) => switch (data[field]) {
    null => null,
    final bool value => value,
    _ => throw error(field, 'a bool'),
  };

  DateTime dateTime(String field) =>
      optionalDateTime(field) ?? (throw error(field, 'a timestamp'));

  DateTime? optionalDateTime(String field) => switch (data[field]) {
    null => null,
    final Timestamp value => value.toDate(),
    _ => throw error(field, 'a timestamp'),
  };

  /// Reads a stored code (for example an enum) with [parse].
  T parsed<T>(String field, T? Function(Object?) parse) =>
      parse(data[field]) ?? (throw error(field, 'a known code'));
}
