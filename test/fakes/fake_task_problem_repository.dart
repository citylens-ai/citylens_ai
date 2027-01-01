import 'dart:async';
import 'dart:typed_data';

import 'package:citylens_ai/features/task_problems/task_problem.dart';
import 'package:citylens_ai/features/task_problems/task_problem_repository.dart';
import 'package:citylens_ai/models/issue.dart';
import 'package:citylens_ai/models/photo.dart';

import '../fake_issue_repository.dart';

/// [TaskProblemRepository] for tests, in memory. It refuses what the security
/// rules refuse.
class FakeTaskProblemRepository implements TaskProblemRepository {
  FakeTaskProblemRepository(this.issues);

  final FakeIssueRepository issues;
  final Map<String, TaskProblem> problems = {};
  final _changes = StreamController<void>.broadcast();

  /// When set, the live streams fail with it.
  Object? watchError;

  /// When set, [report] and [decide] throw it.
  Object? writeError;

  /// When set, [report] completes only after it, but shows at once (Firestore
  /// without a connection).
  Future<void>? sendWaitsFor;

  /// The decisions that were asked for.
  final List<ProblemDecision> decisions = [];

  void put(TaskProblem problem) {
    problems[problem.issueId] = problem;
    _changes.add(null);
  }

  Stream<T> _watch<T>(T Function() read) async* {
    if (watchError case final error?) throw error;
    yield read();
    await for (final _ in _changes.stream) {
      yield read();
    }
  }

  @override
  Stream<List<TaskProblem>> watchUndecided() => _watch(
    () => [
      for (final problem in problems.values)
        if (problem.state == ProblemState.waiting ||
            problem.state == ProblemState.postponed)
          problem,
    ],
  );

  @override
  Stream<TaskProblem?> watchProblem(String issueId) =>
      _watch(() => problems[issueId]);

  @override
  Future<TaskProblem?> getProblem(String issueId) async => problems[issueId];

  bool _isOpen(String issueId) =>
      (issues.issues[issueId]?.status ?? IssueStatus.fixed) !=
      IssueStatus.fixed;

  @override
  Future<void> report({
    required String issueId,
    required String userId,
    required ProblemReason reason,
    String? text,
    Uint8List? jpeg,
  }) async {
    if (writeError case final error?) throw error;
    final old = problems[issueId];
    if (!_isOpen(issueId) || (old?.keepsOutOfRoute(DateTime.now()) ?? false)) {
      throw StateError('permission-denied');
    }
    final photoId = jpeg == null ? null : 'problem-photo-$issueId';
    if (jpeg != null) {
      issues.putPhoto(
        Photo(
          id: photoId!,
          issueId: issueId,
          takenBy: userId,
          kind: PhotoKind.escalation,
          takenAt: DateTime.now(),
          jpeg: jpeg,
        ),
      );
    }
    put(
      TaskProblem(
        issueId: issueId,
        state: ProblemState.waiting,
        reason: reason,
        reportedBy: userId,
        reportedAt: DateTime.now(),
        text: text,
        photoId: photoId,
      ),
    );
    await sendWaitsFor;
  }

  @override
  Future<DecisionOutcome> decide(
    TaskProblem problem,
    ProblemDecision decision, {
    required String managerId,
  }) async {
    decisions.add(decision);
    if (writeError case final error?) throw error;
    if (!_isOpen(problem.issueId)) return DecisionOutcome.issueClosed;
    if (!identical(problems[problem.issueId], problem)) {
      return DecisionOutcome.changedMeanwhile;
    }
    put(
      TaskProblem(
        issueId: problem.issueId,
        state: switch (decision) {
          BackToRoute() => ProblemState.route,
          Postpone() => ProblemState.postponed,
          CloseWithoutRepair() => ProblemState.closed,
        },
        reason: problem.reason,
        reportedBy: problem.reportedBy,
        reportedAt: problem.reportedAt,
        text: problem.text,
        photoId: problem.photoId,
        postponedUntil: decision is Postpone ? decision.until : null,
      ),
    );
    if (decision is CloseWithoutRepair) {
      issues.closeWithoutRepair(problem.issueId);
    }
    return DecisionOutcome.done;
  }
}
