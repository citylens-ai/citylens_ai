import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/issue_repository.dart';
import '../../models/issue.dart';
import '../report/report.dart';
import '../report/report_repository.dart';
import '../village_map/seen_repository.dart';
import 'seen_status_store.dart';

/// Finds out that the crew planned or fixed an issue that this resident
/// reported, or marked "I see it too" (SF-23, FR-8).
///
/// It compares the live status of every such issue with the last status the
/// resident was told about. So it works the same for a change that comes while
/// the app is open and for one from while it was closed.
///
/// It reads what S-7 reads: the resident's own two lists, and one document for
/// each of their issues that is not fixed yet. While S-7 is open, Firestore
/// uses the same listeners for both.
class StatusNews extends ChangeNotifier {
  StatusNews({
    required this._issues,
    required this._reports,
    required this._seenRepository,
    this._store = const SeenStatusStore(),
  });

  final IssueRepository _issues;
  final ReportRepository _reports;
  final SeenRepository? _seenRepository;
  final SeenStatusStore _store;

  /// At the start of the app the issues arrive one after another. Waiting a
  /// moment makes one message of them.
  static const Duration settleTime = Duration(milliseconds: 800);

  String? _userId;
  Map<String, IssueStatus> _told = {};
  final Map<String, StreamSubscription<Issue?>> _watched = {};
  final List<StreamSubscription<void>> _lists = [];
  Set<String>? _reported;
  Set<String>? _marked;

  final Map<String, Issue> _changed = {};
  Timer? _settling;

  /// The changed issues to tell about, until [dismiss].
  List<Issue> get changes => List.unmodifiable(_changes);
  List<Issue> _changes = const [];

  void _publish() {
    _changes = [..._changed.values];
    notifyListeners();
  }

  /// The signed-in resident. Call it only when the session is checked.
  Future<void> start(String userId) async {
    if (userId == _userId) return;
    _reset();
    _userId = userId;
    unawaited(_store.deleteOthers(userId));
    final told = await _store.load(userId);
    if (_userId != userId) return; // signed out in the meantime
    _told = told ?? {};
    _lists
      ..add(
        _reports.watchMyReports(userId).listen((reports) {
          _reported = {
            for (final Report report in reports)
              if (!report.waitingToSend) report.issueId,
          };
          _watchIssues();
        }, onError: _onError),
      )
      ..addAll([
        ?_seenRepository?.watchSeen(userId).listen((entries) {
          _marked = {for (final entry in entries) entry.issueId};
          _watchIssues();
        }, onError: _onError),
      ]);
  }

  /// Signed out: nothing about this account stays on the phone.
  void stop() {
    _reset();
    unawaited(_store.deleteOthers(null));
  }

  void _reset() {
    _userId = null;
    for (final subscription in [..._lists, ..._watched.values]) {
      unawaited(subscription.cancel());
    }
    _lists.clear();
    _watched.clear();
    _reported = _marked = null;
    _told = {};
    _settling?.cancel();
    _settling = null;
    if (_changed.isEmpty) return;
    _changed.clear();
    _publish();
  }

  void _onError(Object error) => debugPrint('Status news: $error');

  void _watchIssues() {
    for (final id in {...?_reported, ...?_marked}) {
      // A fixed issue never changes again.
      if (_told[id] == IssueStatus.fixed || _watched.containsKey(id)) continue;
      _watched[id] = _issues.watchIssue(id).listen(_onIssue, onError: _onError);
    }
  }

  void _onIssue(Issue? issue) {
    if (issue == null) return;
    final told = _told[issue.id];
    final changed = _changed.remove(issue.id) != null;
    if (told == null ||
        told == issue.status ||
        issue.status == IssueStatus.received) {
      // Seen for the first time, already told, or taken back to "received":
      // nothing to say, and a message about a change that is over goes away.
      if (told != issue.status) _save({issue.id: issue.status});
      if (changed) _publish();
      return;
    }
    _changed[issue.id] = issue;
    _settling?.cancel();
    _settling = Timer(settleTime, () {
      _settling = null;
      _publish();
    });
  }

  /// The message is on the screen now: never tell about these changes again,
  /// not even when the app is closed before the resident closes the message.
  void markShown() => _save({
    for (final issue in changes)
      if (_told[issue.id] != issue.status) issue.id: issue.status,
  });

  void _save(Map<String, IssueStatus> statuses) {
    final userId = _userId;
    if (statuses.isEmpty || userId == null) return;
    _told.addAll(statuses);
    unawaited(_store.save(userId, _told));
  }

  void dismiss() {
    // Not a change that came a moment ago and is not in the message yet.
    for (final issue in _changes) {
      if (identical(_changed[issue.id], issue)) _changed.remove(issue.id);
    }
    _changes = const [];
    notifyListeners();
  }

  @override
  void dispose() {
    _reset();
    super.dispose();
  }
}
