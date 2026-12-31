import 'dart:async';

import 'package:citylens_ai/features/staff/staff_repository.dart';

/// [StaffRepository] for tests, in memory.
class FakeStaffRepository implements StaffRepository {
  FakeStaffRepository([List<StaffMember> staff = const []])
    : _staff = [...staff];

  final List<StaffMember> _staff;
  final _changes = StreamController<void>.broadcast();

  /// Every worker given to [add], in order.
  final List<NewWorker> added = [];

  /// Thrown by the next call.
  StaffFailure? failNext;

  /// When set, [setActive] waits for it.
  Completer<void>? hold;

  void _maybeFail() {
    final failure = failNext;
    failNext = null;
    if (failure != null) throw StaffException(failure);
  }

  @override
  Stream<List<StaffMember>> watchCrew() async* {
    yield sortedStaff(_staff);
    await for (final _ in _changes.stream) {
      yield sortedStaff(_staff);
    }
  }

  @override
  Future<void> add(NewWorker worker) async {
    added.add(worker);
    _maybeFail();
    _staff.add(
      StaffMember(uid: worker.code, name: worker.name, code: worker.code),
    );
    _changes.add(null);
  }

  @override
  Future<void> setActive(String uid, {required bool active}) async {
    await hold?.future;
    _maybeFail();
    final i = _staff.indexWhere((member) => member.uid == uid);
    final old = _staff[i];
    _staff[i] = StaffMember(
      uid: uid,
      name: old.name,
      email: old.email,
      code: old.code,
      addedAt: old.addedAt,
      active: active,
    );
    _changes.add(null);
  }
}
