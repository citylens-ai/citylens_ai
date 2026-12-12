import 'dart:async';

import 'package:citylens_ai/data/issue_repository.dart';
import 'package:citylens_ai/models/issue.dart';

/// In-memory [IssueRepository] for tests. No Firebase needed.
class FakeIssueRepository implements IssueRepository {
  final Map<String, Issue> _issues = {};
  final StreamController<void> _changes = StreamController.broadcast();

  /// All stored issues, by id.
  Map<String, Issue> get issues => Map.unmodifiable(_issues);

  /// Adds or replaces an issue, as the server would.
  void put(Issue issue) {
    _issues[issue.id] = issue;
    _changes.add(null);
  }

  @override
  Future<Issue?> getIssue(String id) async => _issues[id];

  @override
  Stream<Issue?> watchIssue(String id) async* {
    yield _issues[id];
    await for (final _ in _changes.stream) {
      yield _issues[id];
    }
  }
}
