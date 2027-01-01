import 'dart:async';

import 'package:citylens_ai/features/village_map/seen_repository.dart';

import '../fake_issue_repository.dart';

/// In-memory [SeenRepository]. It counts on [issues], like the transaction.
class FakeSeenRepository implements SeenRepository {
  FakeSeenRepository(this.issues);

  final FakeIssueRepository issues;
  final Map<String, List<SeenIssue>> seen = {};
  final StreamController<void> _changes = StreamController.broadcast();

  /// When set, the next [markSeen] calls fail with it.
  Object? error;

  /// When set, [watchSeen] fails with it.
  Object? watchError;

  /// When set, [markSeen] answers only after this.
  Future<void>? waitsFor;

  /// When set, the answer of [markSeen], without counting.
  SeenOutcome? answer;
  int calls = 0;

  void add(String userId, String issueId, DateTime day) {
    (seen[userId] ??= []).add(SeenIssue(issueId: issueId, day: day));
    _changes.add(null);
  }

  @override
  Stream<List<SeenIssue>> watchSeen(String userId) async* {
    if (watchError case final error?) throw error;
    yield [...?seen[userId]];
    await for (final _ in _changes.stream) {
      yield [...?seen[userId]];
    }
  }

  @override
  Future<SeenOutcome> markSeen({
    required String issueId,
    required String userId,
  }) async {
    calls++;
    await waitsFor;
    if (error case final error?) throw error;
    if (answer case final answer?) return answer;
    issues.countOneMore(issueId);
    add(userId, issueId, DateTime(2026, 12, 20));
    return SeenOutcome.counted;
  }
}
