import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/issue.dart';
import 'firestore_mappers.dart';
import 'issue_repository.dart';

/// [IssueRepository] on Cloud Firestore (collection `issues`).
class FirestoreIssueRepository implements IssueRepository {
  FirestoreIssueRepository([FirebaseFirestore? firestore])
    : _db = firestore ?? FirebaseFirestore.instance;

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
}
