import 'dart:typed_data';

import '../location/geohash.dart';
import '../logic/priority.dart';
import '../models/issue.dart';
import '../models/photo.dart';
import '../models/report.dart';

/// The three document ids of one report. They are created ONCE per report
/// draft, before sending. If the resident taps "Send" twice, or the app
/// retries, the same ids are used again, so only one report is saved.
class ReportIds {
  const ReportIds({
    required this.reportId,
    required this.issueId,
    required this.photoId,
  });

  final String reportId;
  final String issueId;
  final String photoId;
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
  });

  final ReportIds ids;
  final String userId;
  final IssueType type;

  /// From the AI, or the default when [classificationPending] is true.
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

  /// The blurred, compressed photo. Never the original (FR-23).
  final Uint8List jpeg;
}

/// Saves residents' reports. Interface with a Firestore implementation and
/// a fake for tests (same pattern as AuthRepository).
abstract class ReportRepository {
  /// New, unused ids for one report draft.
  ReportIds newIds();

  /// Saves the photo, a new issue (status "received") and the report
  /// together: either all three are saved or none (one batch write).
  /// In Sprint 01 every report creates a new issue (no 30 m merge yet).
  ///
  /// Safe to call twice with the same [NewReport.ids]: the report is saved
  /// only once. Throws an [ArgumentError] for invalid data.
  Future<void> submit(NewReport report);

  /// The reports of [userId], newest first, updated live (S-7, FR-7).
  /// A report that waits in the local queue (offline) is included, with
  /// [Report.waitingToSend] true. Documents that cannot be read are skipped.
  Stream<List<Report>> watchMyReports(String userId);
}

/// Newest first. Used by the real repository and the fake.
List<Report> newestFirst(Iterable<Report> reports) =>
    reports.toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));

/// The issue, report and photo that [report] creates. Shared by the real
/// repository and the fake, so both build exactly the same documents.
/// The times are placeholders: Firestore writes the server time instead.
({Issue issue, Report report, Photo photo}) buildReportDocuments(
  NewReport report,
) {
  _check(report);
  final now = DateTime.now();
  final ids = report.ids;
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
    ),
    photo: Photo(
      id: ids.photoId,
      issueId: ids.issueId,
      takenBy: report.userId,
      kind: PhotoKind.report,
      takenAt: now,
      jpeg: report.jpeg,
    ),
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
  if (r.jpeg.isEmpty || r.jpeg.length >= Photo.maxBytes) {
    throw ArgumentError.value(
      r.jpeg.length,
      'jpeg',
      'must be 1 to ${Photo.maxBytes - 1} bytes',
    );
  }
}
