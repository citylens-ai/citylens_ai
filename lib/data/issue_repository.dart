import 'dart:typed_data';

import '../features/close_task/repair_check.dart';
import '../features/close_task/resident_texts.dart';
import '../models/issue.dart';
import '../models/photo.dart';

/// Reads issues. The screens use this interface, never Firestore directly,
/// so tests can pass a fake (same pattern as AuthRepository).
///
/// Shared by several features: SF-2 uses [getIssue] and [watchIssue];
/// SF-3..SF-6 add their own queries here (for example the open issues for
/// the daily route or the ops room). Add new methods; do not change the
/// signatures of existing ones, so code that already uses them keeps working.
///
/// Issues are created only together with their first report and photo, in
/// one batch: see ReportRepository.submit.
abstract class IssueRepository {
  /// The issue with [id], or null when it does not exist.
  Future<Issue?> getIssue(String id);

  /// The issue with [id] now and after every change (null when missing).
  /// Used for live status updates (FR-8).
  Stream<Issue?> watchIssue(String id);

  // ---------------------------------------------------------------- SF-5

  /// The photo with [photoId] (for example the issue's original photo on
  /// S-5), or null when it does not exist. Only crew and manager may read
  /// photos (firestore.rules).
  Future<Photo?> getPhoto(String photoId);

  /// The texts (FR-20) and photo ids (FR-76) of the reports of the issue,
  /// without who sent them. One read, at most [maxReportsRead] reports, in no order. Only
  /// crew and manager may do this (firestore.rules).
  Future<List<IssueReport>> getIssueReports(String issueId);

  /// The id of the "after" photo of an issue (SF-22). It is made from the issue
  /// id, so the village map finds the photo (FR-48) without a new field in the
  /// issue. Issues that an older app closed have another id. A retry of the same
  /// closing writes the same documents.
  String afterPhotoId(String issueId);

  /// Closes the issue (FR-21): in ONE atomic batch it writes the "after"
  /// photo, sets the issue to "fixed" with the closing time, and writes the
  /// [IssueClosure] record with [closedBy]. [jpeg] must already be blurred
  /// and compressed (PhotoProcessor, FR-23).
  ///
  /// Offline, Firestore keeps the batch on the device and sends it when the
  /// connection returns: the local issue is "fixed" at once, and the
  /// returned Future completes only after the server confirmed it.
  Future<void> closeIssue({
    required String issueId,
    required String closedBy,
    required String afterPhotoId,
    required Uint8List jpeg,
    RepairCheck? check,
  });

  /// What the AI said when the issue was closed (SF-24, FR-36), or null when
  /// it was closed without an answer. Only crew and manager may read it.
  Future<RepairCheck?> getRepairCheck(String issueId);

  // ---------------------------------------------------------------- SF-6

  /// All issues (open and fixed) now and after every change, for the ops
  /// room (S-8, FR-24). Filtering and the metrics run on the device on this
  /// one stream, so they cost no extra reads. Read by crew and manager.
  Stream<List<Issue>> watchIssues();

  /// Marks the issue urgent, or cancels it (FR-25). Only a manager may do
  /// this (firestore.rules); an urgent issue is first in the next route.
  Future<void> setUrgent(String issueId, {required bool urgent});

  // ---------------------------------------------------------------- SF-17

  /// Marks a received issue as planned, or takes it back to "received"
  /// (FR-68). Only a manager may do this, and never with a fixed issue
  /// (firestore.rules). "Planned" means approved for work; it is not a date,
  /// and the daily route does not depend on it.
  ///
  /// Offline, the returned Future waits for the server (see closeIssue).
  Future<void> setPlanned(String issueId, {required bool planned});

  // ---------------------------------------------------------------- SF-4

  /// The open issues (status "received" or "planned") now and after every
  /// change, for the daily route (S-2, FR-12). Choosing the 15 stops and
  /// their order happens on the device (lib/features/daily_route/route_planner.dart).
  /// Offline, the last loaded list comes from the local cache (NFR-16).
  Stream<List<Issue>> watchOpenIssues();

  // ---------------------------------------------------------------- SF-26

  /// True while [watchOpenIssues] shows only the copy on the phone, because
  /// the server did not answer: the list may be old, or never loaded.
  Stream<bool> watchOpenIssuesFromPhone();

  // ---------------------------------------------------------------- SF-22

  /// The issues that were fixed at [start] or later, now and after every
  /// change, for the village map (S-9, FR-48).
  Stream<List<Issue>> watchFixedSince(DateTime start);
}
