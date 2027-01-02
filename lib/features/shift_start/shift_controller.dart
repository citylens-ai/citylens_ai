import 'dart:async';

import 'package:flutter/foundation.dart';

import 'crew_shift.dart';
import 'materials.dart';
import 'shift_store.dart';

/// The shift of the signed-in worker (SF-26, FR-44). It lives as long as the
/// app; the app tells it who is signed in.
class ShiftController extends ChangeNotifier {
  ShiftController({this.store = const ShiftStore(), this.clock = DateTime.now});

  final ShiftStore store;
  final DateTime Function() clock;

  String? _uid;
  bool _loading = false;
  bool _disposed = false;
  CrewShift? _shift;

  /// Marks made on S-10 before the shift starts. They are as short-lived as a
  /// shift, so yesterday's marks are not shown today.
  CrewShift? _marks;
  Timer? _expiry;

  /// Reads and writes run one after the other, so an old write never wins.
  Future<void> _queue = Future.value();

  /// True until the phone was read: neither S-10 nor S-2 may show before it.
  bool get isLoading => _loading;

  /// The open shift, or null.
  CrewShift? get active => _ifActive(_shift);

  CrewShift? _ifActive(CrewShift? shift) =>
      shift != null && shift.isActiveAt(clock()) ? shift : null;

  /// [uid] is null when nobody is signed in, or when it is not a worker.
  void onUserChanged(String? uid) {
    if (uid == _uid) return;
    _uid = uid;
    _shift = null;
    _marks = null;
    _loading = uid != null;
    _watchExpiry();
    _notify();
    if (uid == null) return;
    _enqueue(() async {
      final shift = await store.load(uid, clock());
      // Somebody else signed in meanwhile.
      if (_disposed || _uid != uid) return;
      _shift = shift;
      _loading = false;
      _watchExpiry();
      _notify();
    });
  }

  /// Opens a shift. Does nothing when one is open already.
  void start() {
    if (_uid == null || _loading || active != null) return;
    _shift = CrewShift(
      startedAt: clock(),
      taken: _ifActive(_marks)?.taken ?? const {},
    );
    _marks = null;
    _save();
    _watchExpiry();
    _notify();
  }

  void end() {
    final uid = _uid;
    if (uid == null || _shift == null) return;
    _shift = null;
    _marks = null;
    _enqueue(() => store.delete(uid));
    _watchExpiry();
    _notify();
  }

  bool hasTaken(MaterialNeed need) =>
      (active ?? _ifActive(_marks))?.hasTaken(need) ?? false;

  void setTaken(MaterialNeed need, {required bool isTaken}) {
    if (active case final shift?) {
      _shift = shift.withTaken(need, isTaken: isTaken);
      _save();
    } else {
      final marks = _ifActive(_marks) ?? CrewShift(startedAt: clock());
      _marks = marks.withTaken(need, isTaken: isTaken);
    }
    _notify();
  }

  /// Ends a shift that is too old. Also called when the app is opened again: a
  /// timer does not run while the phone sleeps.
  void check() {
    if (_shift == null) return;
    if (active == null) {
      end();
    } else {
      _watchExpiry();
    }
  }

  void _watchExpiry() {
    _expiry?.cancel();
    final shift = _shift;
    _expiry = shift == null
        ? null
        : Timer(shift.startedAt.add(maxShift).difference(clock()), check);
  }

  void _save() {
    final uid = _uid!;
    final shift = _shift!;
    _enqueue(() => store.save(uid, shift));
  }

  void _enqueue(Future<void> Function() step) =>
      _queue = _queue.then((_) => step());

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _expiry?.cancel();
    super.dispose();
  }
}
