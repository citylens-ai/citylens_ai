import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/issue_repository.dart';
import '../../models/issue.dart';
import '../ops_room/recent_days.dart';
import '../report/report.dart';
import '../report/report_repository.dart';
import 'seen_repository.dart';

/// What the village map (S-9) shows, live: the open issues, the issues fixed in
/// the last 7 days, and the issues this resident already reported.
///
/// A ChangeNotifier, so the map and an open issue sheet follow the same data.
class VillageMapData extends ChangeNotifier {
  VillageMapData({
    required IssueRepository issues,
    required ReportRepository reports,
    required SeenRepository? seen,
    required String userId,
    DateTime Function() now = DateTime.now,
  }) : _now = now {
    _listen(
      issues.watchOpenIssues(),
      (list) => _open = list,
      onError: () => hasError = true,
    );
    // Without the fixed issues the map is still useful.
    _listen(
      issues.watchFixedSince(startOfRecentDays(now())),
      (list) => _fixed = list,
    );
    // When one of these two cannot be read, the button stays: the server
    // checks again and never counts anybody twice.
    _listen<List<Report>>(
      reports.watchMyReports(userId),
      (list) => _reported = {
        for (final report in list)
          if (!report.waitingToSend) report.issueId,
      },
      onError: () => _reported ??= const {},
    );
    if (seen == null) {
      _seen = const {};
    } else {
      _listen<List<SeenIssue>>(
        seen.watchSeen(userId),
        (list) => _seen = {for (final entry in list) entry.issueId},
        onError: () => _seen ??= const {},
      );
    }
  }

  final DateTime Function() _now;
  final List<StreamSubscription<void>> _subscriptions = [];

  List<Issue>? _open;
  List<Issue> _fixed = const [];
  Set<String>? _reported;
  Set<String>? _seen;

  /// The open issues could not be read.
  bool hasError = false;

  void _listen<T>(
    Stream<T> stream,
    void Function(T) onData, {
    void Function()? onError,
  }) => _subscriptions.add(
    stream.listen(
      (value) {
        onData(value);
        notifyListeners();
      },
      onError: (Object e) {
        debugPrint('Village map: $e');
        onError?.call();
        notifyListeners();
      },
    ),
  );

  bool get isLoading => _open == null && !hasError;

  /// The most severe first, and the newest first among the same severity.
  List<Issue> get open => [...?_open]
    ..sort((a, b) {
      final bySeverity = b.severity.compareTo(a.severity);
      return bySeverity != 0 ? bySeverity : b.createdAt.compareTo(a.createdAt);
    });

  /// The newest first. Checked again here: the day can change while the map is
  /// open.
  List<Issue> get fixed => [
    for (final issue in _fixed)
      if (isRecentlyFixed(issue, _now())) issue,
  ]..sort((a, b) => b.closedAt!.compareTo(a.closedAt!));

  /// The newest version of [issue], or itself when it is on no list now.
  Issue latest(Issue issue) => [
    ...?_open,
    ..._fixed,
  ].firstWhere((other) => other.id == issue.id, orElse: () => issue);

  /// Whether this resident was counted for the issue; null while loading.
  bool? isMine(String issueId) {
    if ((_reported?.contains(issueId) ?? false) ||
        (_seen?.contains(issueId) ?? false)) {
      return true;
    }
    return _reported == null || _seen == null ? null : false;
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    super.dispose();
  }
}
