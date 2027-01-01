/// An issue that the resident marked "I see it too" (SF-22, FR-34).
class SeenIssue {
  const SeenIssue({required this.issueId, required this.day});

  final String issueId;

  /// Midnight of that day. Only the day is saved, never the hour.
  final DateTime day;
}

enum SeenOutcome {
  /// The number of reporters went up by one.
  counted,

  /// This resident was counted before, by a report or by the button.
  alreadyCounted,

  /// The issue was fixed (or removed) in the meantime: nothing was saved.
  closed,
}

/// "I see it too" on the village map. The screens use this interface, so tests
/// can pass a fake.
abstract class SeenRepository {
  /// The issues that [userId] marked, now and after every change.
  Stream<List<SeenIssue>> watchSeen(String userId);

  /// Counts [userId] as one more reporter of the issue, once. It needs the
  /// server: it throws when there is no answer or when it is refused, and then
  /// the screen must not say that it worked.
  Future<SeenOutcome> markSeen({
    required String issueId,
    required String userId,
  });
}
