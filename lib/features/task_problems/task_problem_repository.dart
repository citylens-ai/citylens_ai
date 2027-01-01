import 'dart:typed_data';

import 'task_problem.dart';

/// The problems of tasks (SF-8), for crew and managers only. firestore.rules
/// enforces it.
abstract class TaskProblemRepository {
  /// Every problem that waits for a decision or was postponed, live. Also
  /// those of issues that were closed since.
  Stream<List<TaskProblem>> watchUndecided();

  /// The problem of one task, live; null when none was ever reported.
  Stream<TaskProblem?> watchProblem(String issueId);

  /// The problem as the server has it now.
  Future<TaskProblem?> getProblem(String issueId);

  /// Saves a problem and its photo together. [jpeg] is already blurred.
  ///
  /// Without a connection it is kept on the phone, and the Future completes
  /// only after the server answered (like closing a task). The server refuses
  /// it when the task has an undecided problem or is closed.
  Future<void> report({
    required String issueId,
    required String userId,
    required ProblemReason reason,
    String? text,
    Uint8List? jpeg,
  });

  /// The decision of a manager. Needs a connection: it is never kept on the
  /// phone, and it throws when the server did not confirm it.
  Future<DecisionOutcome> decide(
    TaskProblem problem,
    ProblemDecision decision, {
    required String managerId,
  });
}
