/// Why a worker cannot do a task now (SF-8, FR-22, FR-47). [code] is the value
/// stored in Firestore.
enum ProblemReason {
  missingMaterials('missing_materials'),
  contractor('contractor'),
  safety('safety'),
  wrongPlace('wrong_place'),
  notFound('not_found'),

  /// The only reason with a text.
  other('other');

  const ProblemReason(this.code);

  final String code;

  static ProblemReason? fromCode(Object? code) {
    for (final reason in values) {
      if (reason.code == code) return reason;
    }
    return null;
  }
}

/// What the manager decided about a problem. [code] is stored in Firestore.
enum ProblemState {
  /// No decision yet: the task is in no route.
  waiting('waiting'),

  /// In no route until [TaskProblem.postponedUntil].
  postponed('postponed'),

  /// Back in the route.
  route('route'),

  /// The issue was closed without a repair (FR-60).
  closed('closed');

  const ProblemState(this.code);

  final String code;

  static ProblemState? fromCode(Object? code) {
    for (final state in values) {
      if (state.code == code) return state;
    }
    return null;
  }
}

/// The last problem that was reported with one task. The document id is the
/// issue id, so a task has one open problem at most. Only crew and managers
/// can read it: it says who reported, and the issue itself is public.
class TaskProblem {
  const TaskProblem({
    required this.issueId,
    required this.state,
    required this.reason,
    required this.reportedBy,
    required this.reportedAt,
    this.text,
    this.photoId,
    this.postponedUntil,
  });

  static const int maxTextLength = 120;

  final String issueId;
  final ProblemState state;
  final ProblemReason reason;

  /// The user id. The name is looked up when it is shown.
  final String reportedBy;
  final DateTime reportedAt;

  /// Only with [ProblemReason.other].
  final String? text;
  final String? photoId;

  /// Midnight (phone time) of the day the task is back in the route.
  final DateTime? postponedUntil;

  /// Whether the task stays out of the routes at [now].
  bool keepsOutOfRoute(DateTime now) => switch (state) {
    ProblemState.waiting => true,
    ProblemState.postponed => postponedUntil?.isAfter(now) ?? false,
    ProblemState.route || ProblemState.closed => false,
  };
}

/// What the manager chooses for a problem.
sealed class ProblemDecision {
  const ProblemDecision();
}

class BackToRoute extends ProblemDecision {
  const BackToRoute();
}

class Postpone extends ProblemDecision {
  const Postpone(this.until);

  final DateTime until;
}

/// The issue is closed, and it does not count as a repair.
class CloseWithoutRepair extends ProblemDecision {
  const CloseWithoutRepair();
}

enum DecisionOutcome {
  done,

  /// Another manager decided, or the problem was reported again. Nothing was
  /// changed.
  changedMeanwhile,

  /// The issue was closed in the meantime. Nothing was changed.
  issueClosed,
}
