import 'staff_code.dart';

/// One worker in the list of the manager (SF-21).
class StaffMember {
  const StaffMember({
    required this.uid,
    this.name,
    this.email,
    this.code,
    this.active = true,
    this.addedAt,
  });

  final String uid;
  final String? name;

  /// Only of accounts from before the codes: they have nothing else to be
  /// recognised by.
  final String? email;
  final String? code;

  /// False after the manager removed the worker.
  final bool active;
  final DateTime? addedAt;

  String get title => name ?? email ?? uid;
}

/// Active workers first, then by name.
List<StaffMember> sortedStaff(Iterable<StaffMember> staff) =>
    staff.toList()..sort((a, b) {
      if (a.active != b.active) return a.active ? -1 : 1;
      return a.title.toLowerCase().compareTo(b.title.toLowerCase());
    });

enum StaffFailure {
  network,

  /// The email belongs to another account. That account is never touched.
  emailInUse,
  emailRefused,

  /// The account was not finished and was removed again. Nothing is left.
  notCreated,

  /// The connection was lost in the middle, and it is not known whether the
  /// account was finished. Trying again continues from there.
  unfinished,
  notAllowed,
  unknown,
}

class StaffException implements Exception {
  const StaffException(this.failure);

  final StaffFailure failure;

  @override
  String toString() => 'StaffException(${failure.name})';
}

/// A worker that is being added. The screen keeps it, so that a second try
/// continues the first one instead of making a second account.
class NewWorker {
  NewWorker({required this.name, this.email})
    : code = newStaffCode(),
      password = newFirstPassword();

  final String name;

  /// Null: the worker has no email.
  final String? email;

  /// Replaced only if the code is taken, before the worker exists.
  String code;

  /// Only here, in the memory of the screen that shows it once.
  final String password;

  /// The address of the Auth account, and its id once it was made.
  String? signInEmail;
  String? uid;
}

/// The workers, for managers only (SF-21). firestore.rules enforces it.
abstract class StaffRepository {
  Stream<List<StaffMember>> watchCrew();

  /// Creates the account of [worker] and its documents. The manager stays
  /// signed in. Throws a [StaffException].
  Future<void> add(NewWorker worker);

  /// Switches the access of a worker off or on. Completes only after the server
  /// did it, and never waits on the phone. Throws a [StaffException].
  Future<void> setActive(String uid, {required bool active});
}
