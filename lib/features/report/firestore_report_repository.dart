import 'package:cloud_firestore/cloud_firestore.dart';

import '../../firebase/default_firebase.dart';
import 'report.dart';
import '../../data/firestore_mappers.dart';
import 'report_repository.dart';

/// [ReportRepository] on Cloud Firestore.
class FirestoreReportRepository implements ReportRepository {
  FirestoreReportRepository([this._firestore]);

  final FirebaseFirestore? _firestore;

  /// Created on first use (`late`), so the app can create this repository
  /// in tests that never send a report, without Firebase.
  late final FirebaseFirestore _db = _firestore ?? defaultFirestore();

  /// Report ids that were already sent once from this device session.
  final Set<String> _tried = {};

  /// Sends that are still running, by report id. A second call with the
  /// same ids gets the same Future instead of a second write.
  final Map<String, Future<void>> _sending = {};

  @override
  ReportIds newIds() => ReportIds(
    // doc() without a path creates a random id on the device. Nothing is
    // written yet.
    reportId: _db.collection(Collections.reports).doc().id,
    issueId: _db.collection(Collections.issues).doc().id,
    photoId: _db.collection(Collections.photos).doc().id,
  );

  @override
  Future<void> submit(NewReport report) async {
    final id = report.ids.reportId;
    final sending = _sending[id] ??= _write(report);
    try {
      await sending;
    } catch (_) {
      _sending.remove(id); // allow a retry after a failure
      rethrow;
    }
  }

  Future<void> _write(NewReport report) async {
    final docs = buildReportDocuments(report);
    final reportRef = _db.collection(Collections.reports).doc(docs.report.id);

    // A retry after an earlier send that did reach the server: done.
    // (The rules allow create only, so writing again would be refused.)
    // Only on a retry: the first send goes straight to the batch, so that
    // offline it is queued at once instead of waiting for this read.
    if (!_tried.add(docs.report.id) && await _exists(reportRef)) return;

    // The security rules require createdAt / takenAt == request.time, so
    // the server writes the time, not the phone.
    final serverTime = FieldValue.serverTimestamp();
    final batch = _db.batch()
      ..set(
        _db.collection(Collections.photos).doc(docs.photo.id),
        photoToFirestore(docs.photo)..['takenAt'] = serverTime,
      )
      ..set(
        _db.collection(Collections.issues).doc(docs.issue.id),
        issueToFirestore(docs.issue)..['createdAt'] = serverTime,
      )
      ..set(
        reportRef,
        reportToFirestore(docs.report)..['createdAt'] = serverTime,
      );

    // A batch is atomic: all three documents or none. Offline, it waits in
    // the local cache and is sent when the connection returns, so this
    // Future completes only after the server confirmed the write.
    await batch.commit();
  }

  @override
  Stream<List<Report>> watchMyReports(String userId) => _db
      .collection(Collections.reports)
      // Only an equality filter: Firestore indexes it automatically, so no
      // composite index is needed. A resident has few reports, so they are
      // sorted on the device. The security rules allow exactly this query.
      .where('userId', isEqualTo: userId)
      // Metadata changes too: "waiting to send" goes away when the server
      // confirms the write.
      .snapshots(includeMetadataChanges: true)
      .map((query) => newestFirst(query.docs.map(_reportOrNull).nonNulls));

  Report? _reportOrNull(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final pending = doc.metadata.hasPendingWrites;
    final data = Map<String, Object?>.of(doc.data());
    // A report sent offline has no server time yet (createdAt is null in
    // the local copy): show it with the device time until the server's.
    if (pending && data['createdAt'] == null) {
      data['createdAt'] = Timestamp.now();
    }
    try {
      return reportFromFirestore(doc.id, data, waitingToSend: pending);
    } on FormatException {
      return null; // a broken document must not hide the other reports
    }
  }

  /// Whether the document exists. Offline and not cached: false.
  Future<bool> _exists(DocumentReference ref) async {
    try {
      return (await ref.get()).exists;
    } on FirebaseException {
      return false;
    }
  }
}
