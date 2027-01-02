import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../auth/remembered_email.dart';
import '../drive_mode/drive_store.dart';
import '../report/unsent_report_store.dart';
import '../shift_start/shift_store.dart';
import '../status_news/seen_status_store.dart';

/// Deletes everything about a deleted account from this phone (SF-25, FR-62).
///
/// The language, the appearance and the role picked on S-0 belong to the phone
/// and not to the account, so they stay.
class PhoneCleanup {
  const PhoneCleanup({
    this.unsent = const UnsentReportStore(),
    this.drive = const DriveFileStore(),
    this.clearDatabase,
    this.deletePhotos,
  });

  final UnsentReportStore unsent;
  final DriveStore drive;

  /// Empties Firestore's own copy on the phone. Only when nobody is signed in:
  /// it also deletes changes that were not sent yet.
  final Future<void> Function()? clearDatabase;

  /// Deletes photos that the camera left in the temporary folder.
  final Future<void> Function()? deletePhotos;

  static const String _key = 'deleted_account';

  /// Call it before the account is deleted. If the app is closed before
  /// [finish], [resume] does the rest at the next start.
  Future<void> begin(String uid) => _quietly(
    () async => (await SharedPreferences.getInstance()).setString(_key, uid),
  );

  /// The account still exists: nothing may be deleted later.
  Future<void> cancel() => _quietly(
    () async => (await SharedPreferences.getInstance()).remove(_key),
  );

  /// The account is gone and nobody is signed in.
  Future<void> finish(String uid) async {
    await deleteFiles(uid);
    if (clearDatabase case final clear?) await _quietly(clear);
    await cancel();
  }

  /// Everything except Firestore's copy. Every step runs, also when another
  /// one fails.
  Future<void> deleteFiles(String uid) async {
    await _quietly(() => unsent.deleteAll(uid));
    await _quietly(() => drive.deleteOthers(null));
    await const SeenStatusStore().deleteOthers(null);
    // Only an account that was a worker before has one (SF-26).
    await const ShiftStore().delete(uid);
    await forgetEmail();
    if (deletePhotos case final delete?) await _quietly(delete);
  }

  /// At the start of the app, before Firestore is used. [signedInUid] is who is
  /// signed in now, or null.
  Future<void> resume(String? signedInUid) async {
    String? uid;
    await _quietly(
      () async => uid = (await SharedPreferences.getInstance()).getString(_key),
    );
    final deleted = uid;
    if (deleted == null) return;
    // The same account is still signed in: it was not deleted.
    if (deleted == signedInUid) return cancel();
    if (signedInUid == null) return finish(deleted);
    await _quietly(() => unsent.deleteAll(deleted));
    await const ShiftStore().delete(deleted);
    await cancel();
  }

  static Future<void> _quietly(Future<Object?> Function() step) async {
    try {
      await step();
    } catch (e) {
      debugPrint('A step of cleaning the phone failed: $e');
    }
  }
}
