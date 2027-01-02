import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../firebase/default_firebase.dart';
import '../models/issue.dart';
import '../features/close_task/repair_check.dart';
import '../features/close_task/issue_closure.dart';
import '../features/close_task/resident_texts.dart';
import '../models/photo.dart';
import 'firestore_mappers.dart';
import 'issue_repository.dart';

/// [IssueRepository] on Cloud Firestore (collection `issues`).
class FirestoreIssueRepository implements IssueRepository {
  FirestoreIssueRepository([FirebaseFirestore? firestore])
    : _db = firestore ?? defaultFirestore();

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _issues =>
      _db.collection(Collections.issues);

  @override
  Future<Issue?> getIssue(String id) async =>
      _fromSnapshot(await _issues.doc(id).get());

  @override
  Stream<Issue?> watchIssue(String id) =>
      _issues.doc(id).snapshots().map(_fromSnapshot);

  /// Turns a document snapshot into an [Issue] (null when it does not
  /// exist). New queries should reuse it, so all reads parse the same way.
  Issue? _fromSnapshot(DocumentSnapshot<Map<String, dynamic>> snapshot) {
    final data = snapshot.data();
    return data == null ? null : issueFromFirestore(snapshot.id, data);
  }

  // ---------------------------------------------------------------- SF-5

  @override
  Future<Photo?> getPhoto(String photoId) async {
    final snapshot = await _db
        .collection(Collections.photos)
        .doc(photoId)
        .get();
    final data = snapshot.data();
    return data == null ? null : photoFromFirestore(snapshot.id, data);
  }

  @override
  Future<List<IssueReport>> getIssueReports(String issueId) async {
    // No orderBy: with the filter it would need a composite index in the
    // Firebase project. So an issue with more than [maxReportsRead] reports
    // may miss a new one; the screen sorts what was read.
    final query = await _db
        .collection(Collections.reports)
        .where('issueId', isEqualTo: issueId)
        .limit(maxReportsRead)
        .get();
    return [
      // A broken document is left out, it must not hide the others.
      for (final doc in query.docs)
        if (doc.data() case {
          'description': final String text,
          'createdAt': final Timestamp sentAt,
        })
          (
            text: text,
            sentAt: sentAt.toDate(),
            photoIds: [
              if (doc.data()['photoId'] case final String id) id,
              ...extraPhotoIdsOf(doc.data()),
            ],
          ),
    ];
  }

  @override
  String afterPhotoId(String issueId) => '$issueId-after';

  @override
  Future<void> closeIssue({
    required String issueId,
    required String closedBy,
    required String afterPhotoId,
    required Uint8List jpeg,
    RepairCheck? check,
  }) {
    // The security rules require takenAt / closedAt == request.time, so the
    // server writes the time, not the phone. The mappers need a DateTime,
    // so the models get the phone time as a placeholder, and the maps then
    // get the server time instead.
    final serverTime = FieldValue.serverTimestamp();
    final now = DateTime.now();
    final photo = Photo(
      id: afterPhotoId,
      issueId: issueId,
      takenBy: closedBy,
      kind: PhotoKind.after,
      takenAt: now,
      jpeg: jpeg,
    );

    final batch = _db.batch()
      ..set(
        _db.collection(Collections.photos).doc(afterPhotoId),
        photoToFirestore(photo)..['takenAt'] = serverTime,
      )
      ..update(_issues.doc(issueId), issueCloseFields(closedAt: serverTime))
      ..set(
        _db.collection(Collections.issueClosures).doc(issueId),
        issueClosureToFirestore(
          IssueClosure(
            issueId: issueId,
            closedBy: closedBy,
            closedAt: now,
            check: check,
          ),
        )..['closedAt'] = serverTime,
      );

    // Atomic: all three documents or none.
    return batch.commit();
  }

  @override
  Future<RepairCheck?> getRepairCheck(String issueId) async {
    final closure = await _db
        .collection(Collections.issueClosures)
        .doc(issueId)
        .get();
    final data = closure.data();
    return data == null ? null : issueClosureFromFirestore(issueId, data).check;
  }

  // ---------------------------------------------------------------- SF-6

  @override
  Stream<List<Issue>> watchIssues() => _issues.snapshots().map(
    (query) => [
      for (final doc in query.docs) issueFromFirestore(doc.id, doc.data()),
    ],
  );

  @override
  Future<void> setUrgent(String issueId, {required bool urgent}) =>
      _issues.doc(issueId).update(issueUrgentFields(urgent: urgent));

  // A plain update, not a transaction: a transaction does not work offline,
  // and the rules already refuse it when the issue was closed meanwhile.
  @override
  Future<void> setPlanned(String issueId, {required bool planned}) =>
      _issues.doc(issueId).update(issuePlannedFields(planned: planned));

  // One field only: Firestore indexes it automatically, so this query needs no
  // composite index. Fixed issues are never read.
  Query<Map<String, dynamic>> get _openIssues => _issues.where(
    'status',
    whereIn: [IssueStatus.received.code, IssueStatus.planned.code],
  );

  @override
  Stream<List<Issue>> watchOpenIssues() => _openIssues.snapshots().map(
    (query) => [
      for (final doc in query.docs) issueFromFirestore(doc.id, doc.data()),
    ],
  );

  // ---------------------------------------------------------------- SF-26

  // The same query as above: Firestore answers both listeners from one target,
  // so this one costs no extra reads.
  @override
  Stream<bool> watchOpenIssuesFromPhone() => _openIssues
      .snapshots(includeMetadataChanges: true)
      .map((query) => query.metadata.isFromCache)
      .distinct();

  // ---------------------------------------------------------------- SF-22

  @override
  Stream<List<Issue>> watchFixedSince(DateTime start) => _issues
      // Only fixed issues have "closedAt". One field: no composite index.
      .where('closedAt', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
      .snapshots()
      .map(
        (query) => [
          for (final doc in query.docs) issueFromFirestore(doc.id, doc.data()),
        ],
      );
}
