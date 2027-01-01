import 'package:cloud_firestore/cloud_firestore.dart';

import '../../data/firestore_mappers.dart';
import '../../firebase/default_firebase.dart';
import 'coverage_repository.dart';

/// [CoverageRepository] on Cloud Firestore: `coverageCells/{geohash7}` with
/// one field, `lastScannedAt`.
class FirestoreCoverageRepository implements CoverageRepository {
  FirestoreCoverageRepository([FirebaseFirestore? firestore])
    : _db = firestore ?? defaultFirestore();

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _cells =>
      _db.collection(Collections.coverageCells);

  @override
  Stream<List<CoverageCell>> watchCells() => _cells.snapshots().map(
    (query) => [
      for (final doc in query.docs)
        if (doc.data()['lastScannedAt'] case final Timestamp at)
          CoverageCell(geohash: doc.id, lastScannedAt: at.toDate()),
    ],
  );

  @override
  Future<void> saveScanned(Set<String> cells) async {
    if (cells.isEmpty) return;
    try {
      // A transaction, although nothing is read: a normal write would wait on
      // the phone until there is a connection, and only then get its time.
      await _db.runTransaction((tx) async {
        for (final cell in cells) {
          tx.set(_cells.doc(cell), {
            'lastScannedAt': FieldValue.serverTimestamp(),
          });
        }
      }, maxAttempts: 1);
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') throw const CoverageRefused();
      rethrow;
    }
  }
}
