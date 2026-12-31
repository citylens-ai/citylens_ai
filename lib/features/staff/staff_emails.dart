import 'package:cloud_firestore/cloud_firestore.dart';

/// `staffCodes/{code}`: which account a code belongs to (SF-20).
///
/// Everybody who knows the code can read this, because the app needs it before
/// the sign-in. So it holds nothing else.
class StaffEmails {
  const StaffEmails({
    required this.uid,
    required this.email,
    this.newEmail,
    this.oldEmail,
  });

  final String uid;

  /// The address the account signs in with, as far as we know.
  final String email;

  /// Waits until the worker opens its link. From that moment on it is the real
  /// address, but the app learns it only at the next sign-in.
  final String? newEmail;

  /// The address before the last change. Firebase sends it a link that undoes
  /// the change.
  final String? oldEmail;

  /// Every address the account can have now, the likely one first.
  List<String> get all => [email, ?newEmail, ?oldEmail];

  static StaffEmails? fromMap(Map<String, dynamic>? data) => switch (data) {
    {'uid': final String uid, 'email': final String email} => StaffEmails(
      uid: uid,
      email: email,
      newEmail: data['newEmail'] is String ? data['newEmail'] as String : null,
      oldEmail: data['oldEmail'] is String ? data['oldEmail'] as String : null,
    ),
    _ => null,
  };
}

/// Reads and changes `staffCodes/{code}`. Always asks the server: a copy on
/// the phone could be from before a change.
class StaffEmailStore {
  const StaffEmailStore(this._firestore);

  final FirebaseFirestore _firestore;

  DocumentReference<Map<String, dynamic>> _doc(String code) =>
      _firestore.collection('staffCodes').doc(code);

  Future<StaffEmails?> read(String code) async => StaffEmails.fromMap(
    (await _doc(code).get(const GetOptions(source: Source.server))).data(),
  );

  /// A transaction and not an update: without a connection an update waits on
  /// the phone, and the link would be sent before the server knows the address.
  Future<void> _update(String code, Map<String, Object?> data) =>
      _firestore.runTransaction((tx) async => tx.update(_doc(code), data));

  /// Before the link is sent: from now on the code also works with [newEmail].
  Future<void> setWaiting(String code, String newEmail) =>
      _update(code, {'newEmail': newEmail, 'oldEmail': FieldValue.delete()});

  Future<void> clearWaiting(String code) =>
      _update(code, {'newEmail': FieldValue.delete()});

  /// After a sign-in with [email]: the link was opened, or a change was undone.
  Future<void> setCurrent(String code, String email) async {
    final known = await read(code);
    if (known == null || known.email == email) return;
    await _update(code, {
      'email': email,
      'newEmail': FieldValue.delete(),
      'oldEmail': known.email,
    });
  }
}
