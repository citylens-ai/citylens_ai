import 'dart:math';

/// Priority score of an issue (PRD section 11, "חישוב ציון העדיפות", FR-13):
///
///   10 x severity + 2 x min(reportersCount, 10) + min(waitingDays, 14)
///   + 8 x nearSensitivePlace + 5 x rainTomorrow
///
/// Pure function: no Firestore, no clock, so it is easy to test.
/// Issues marked urgent come first in the route no matter the score.
int priorityScore({
  required int severity,
  required int reportersCount,
  required int waitingDays,
  bool nearSensitivePlace = false,
  bool rainTomorrow = false,
}) =>
    10 * severity +
    2 * min<int>(reportersCount, 10) +
    min<int>(waitingDays, 14) +
    (nearSensitivePlace ? 8 : 0) +
    (rainTomorrow ? 5 : 0);

/// The score of a brand-new issue from one report: one reporter, waiting
/// 0 days, no boosts yet. The security rules check exactly this value.
int initialPriorityScore(int severity) =>
    priorityScore(severity: severity, reportersCount: 1, waitingDays: 0);
