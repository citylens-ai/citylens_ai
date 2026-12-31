import 'dart:typed_data';

import 'geohash.dart';
import '../../logic/priority.dart';
import '../../models/issue.dart';
import '../../models/photo.dart';
import 'report.dart';

/// The document ids of one report. They are created ONCE per report
/// draft, before sending. If the resident taps "Send" twice, or the app
/// retries, the same ids are used again, so only one report is saved.
class ReportIds {
  const ReportIds({
    required this.reportId,
    required this.issueId,
    required this.photoId,
    this.extraPhotoIds = const [],
  });

  final String reportId;
  final String issueId;

  /// The main photo.
  final String photoId;

  /// One id for each of [NewReport.extraJpegs], in the same order.
  final List<String> extraPhotoIds;
}

/// Everything the resident's new report needs (S-6, SF-2).
class NewReport {
  const NewReport({
    required this.ids,
    required this.userId,
    required this.type,
    required this.severity,
    required this.lat,
    required this.lng,
    required this.description,
    required this.descriptionHe,
    required this.descriptionAr,
    this.descriptionEn,
    required this.classificationPending,
    required this.jpeg,
    this.extraJpegs = const [],
  });

  final ReportIds ids;
  final String userId;
  final IssueType type;

  /// From the AI. When [classificationPending] is true: chosen by the
  /// resident, or the default.
  final int severity;
  final double lat;
  final double lng;

  /// The resident's own text, in the app language (max 120 characters).
  final String description;

  /// The AI descriptions for the issue (max 120 characters each).
  final String descriptionHe;
  final String descriptionAr;
  final String? descriptionEn;

  /// True when the AI did not classify the photo ("ממתין לסיווג").
  final bool classificationPending;

  /// The blurred, compressed main photo. Never the original (FR-23).
  final Uint8List jpeg;

  /// The other photos (FR-73), blurred too, and smaller than the main one.
  final List<Uint8List> extraJpegs;
}

/// How a report was saved (SF-9).
enum SubmitOutcome {
  /// The report opened a new issue.
  newIssue,

  /// The report joined an open issue, and this resident was counted.
  joined,

  /// The report joined an issue this resident had already reported: saved,
  /// but not counted again.
  alreadyReported,

  /// Saved on the device, sent when the connection returns. It opens a new
  /// issue, because merging needs the server.
  savedOffline,
}

/// The answer to one sent report, with the state of its issue right after.
class SubmitResult {
  const SubmitResult(
    this.outcome, {
    this.status = IssueStatus.received,
    this.reportersCount = 1,
    this.isSafe = true,
  });

  final SubmitOutcome outcome;
  final IssueStatus status;
  final int reportersCount;

  /// False for [SubmitOutcome.savedOffline] when it is not certain that
  /// Firestore's queue on the disk has the report: our own copy must stay.
  final bool isSafe;
}

/// Saves residents' reports. Interface with a Firestore implementation and
/// a fake for tests (same pattern as AuthRepository).
/// How [ReportRepository.edit] ended.
enum EditOutcome {
  saved,

  /// The issue is not "received" any more: the crew is working on it.
  locked,

  /// The type belongs to other reports too, so it stays. Nothing was saved.
  typeLocked,
}

/// Whether the resident may change the type of [report]: only when it opened
/// [issue] and nobody else was counted (FR-31).
bool canChangeType(Report report, Issue issue) =>
    issue.status == IssueStatus.received &&
    issue.reportersCount == 1 &&
    issue.photoId == report.photoId;

abstract class ReportRepository {
  /// New, unused ids for one report draft with [extraPhotos] photos besides
  /// the main one.
  ReportIds newIds({int extraPhotos = 0});

  /// Saves the photos and the report, and either joins the nearest open issue
  /// of the same type up to 30 m away or opens a new one (SF-9, FR-9).
  /// Everything is saved together or not at all.
  ///
  /// Answers after about 10 seconds at most: without a server answer the
  /// report waits on the device ([SubmitOutcome.savedOffline]).
  ///
  /// Safe to call twice with the same [NewReport.ids]: the report is saved
  /// only once. Throws an [ArgumentError] for invalid data.
  Future<SubmitResult> submit(NewReport report);

  /// Sends what [userId] left unsent on this phone, for example because the
  /// app was closed while it was sending. Call it when [userId] is signed in.
  /// Never throws: what cannot be sent now waits for the next call.
  Future<void> sendUnsent(String userId);

  /// The resident replaced a report that could not be sent with another one:
  /// it must not be sent later.
  Future<void> discard(String userId, ReportIds ids);

  /// Changes the type and the text of a sent report (SF-19, FR-31), and with a
  /// new type also its issue. Checks everything again on the server, so it
  /// needs a connection: throws when there is no answer.
  Future<EditOutcome> edit(
    Report report, {
    required IssueType type,
    required String description,
  });

  /// The reports of [userId], newest first, updated live (S-7, FR-7).
  /// A report that waits in the local queue (offline) is included, with
  /// [Report.waitingToSend] true. Documents that cannot be read are skipped.
  Stream<List<Report>> watchMyReports(String userId);
}

/// Newest first. Used by the real repository and the fake.
List<Report> newestFirst(Iterable<Report> reports) =>
    reports.toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));

typedef ReportDocuments = ({
  Issue issue,
  Report report,
  Photo photo,
  List<Photo> extraPhotos,
});

/// The issue, report and photo that [report] creates when it opens a new
/// issue. Shared by the real
/// repository and the fake, so both build exactly the same documents.
/// The times are placeholders: Firestore writes the server time instead.
ReportDocuments buildReportDocuments(NewReport report) {
  _check(report);
  final now = DateTime.now();
  final ids = report.ids;
  Photo photo(String id, Uint8List jpeg) => Photo(
    id: id,
    issueId: ids.issueId,
    takenBy: report.userId,
    kind: PhotoKind.report,
    takenAt: now,
    jpeg: jpeg,
    reportId: ids.reportId,
  );
  return (
    issue: Issue(
      id: ids.issueId,
      type: report.type,
      severity: report.severity,
      status: IssueStatus.received,
      lat: report.lat,
      lng: report.lng,
      geohash: encodeGeohash(report.lat, report.lng),
      priorityScore: initialPriorityScore(report.severity),
      reportersCount: 1,
      createdAt: now,
      descriptionHe: report.descriptionHe,
      descriptionAr: report.descriptionAr,
      descriptionEn: report.descriptionEn,
      photoId: ids.photoId,
      classificationPending: report.classificationPending,
    ),
    report: Report(
      id: ids.reportId,
      userId: report.userId,
      issueId: ids.issueId,
      photoId: ids.photoId,
      type: report.type,
      description: report.description,
      createdAt: now,
      lat: report.lat,
      lng: report.lng,
      extraPhotoIds: ids.extraPhotoIds,
    ),
    photo: photo(ids.photoId, report.jpeg),
    extraPhotos: [
      for (final (i, id) in ids.extraPhotoIds.indexed)
        photo(id, report.extraJpegs[i]),
    ],
  );
}

/// The same checks as the security rules, so a mistake shows up in the
/// app (and in tests) with a clear message instead of "permission denied".
void _check(NewReport r) {
  if (r.severity < 1 || r.severity > 5) {
    throw ArgumentError.value(r.severity, 'severity', 'must be 1 to 5');
  }
  const max = Report.maxDescriptionLength;
  final texts = {
    'description': r.description,
    'descriptionHe': r.descriptionHe,
    'descriptionAr': r.descriptionAr,
    'descriptionEn': ?r.descriptionEn,
  };
  texts.forEach((name, text) {
    if (text.length > max) {
      throw ArgumentError.value(text, name, 'must be at most $max characters');
    }
  });
  for (final jpeg in [r.jpeg, ...r.extraJpegs]) {
    if (jpeg.isEmpty || jpeg.length >= Photo.maxBytes) {
      throw ArgumentError.value(
        jpeg.length,
        'jpeg',
        'must be 1 to ${Photo.maxBytes - 1} bytes',
      );
    }
  }
  final extraIds = r.ids.extraPhotoIds;
  if (extraIds.length != r.extraJpegs.length ||
      extraIds.length > Report.maxExtraPhotos ||
      {r.ids.photoId, ...extraIds}.length != extraIds.length + 1) {
    throw ArgumentError.value(
      extraIds,
      'extraPhotoIds',
      'one different id per photo, at most ${Report.maxExtraPhotos}',
    );
  }
}
