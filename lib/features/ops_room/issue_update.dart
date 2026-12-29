import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../models/issue.dart';

/// What happened to a change that the manager made to an issue.
enum IssueUpdateResult {
  /// The issue is as the manager asked, whoever did it.
  done,

  /// No answer yet: saved on the phone, sent when the connection returns.
  waiting,

  /// Refused, because the issue was closed (or removed) in the meantime.
  closedMeanwhile,

  /// Refused or failed for another reason.
  failed,
}

/// Without an answer after this time, the change is reported as "waiting".
/// The same time as closing a task (S-5).
const Duration issueUpdateTimeout = Duration(seconds: 5);

/// Runs [write], a change of one issue, and tells how it ended.
///
/// Offline, Firestore saves the change on the phone but its Future waits for
/// the server, maybe for hours, so the screen must not wait for it.
///
/// When the write is refused, [read] looks at the issue again: if [isDone]
/// already holds (two quick taps, or another manager), it is not an error.
Future<IssueUpdateResult> runIssueUpdate({
  required Future<void> Function() write,
  required Future<Issue?> Function() read,
  required bool Function(Issue issue) isDone,
  Duration timeout = issueUpdateTimeout,
}) async {
  final sending = write();
  try {
    await sending.timeout(timeout);
    return IssueUpdateResult.done;
  } on TimeoutException {
    // Nobody waits for it any more. If the server refuses it later,
    // Firestore puts the old value back and the lists show it.
    unawaited(
      sending.catchError((Object e) => debugPrint('Late issue update: $e')),
    );
    return IssueUpdateResult.waiting;
  } catch (e) {
    debugPrint('Issue update failed: $e');
  }

  final Issue? issue;
  try {
    issue = await read().timeout(timeout);
  } catch (e) {
    debugPrint('Issue not read after a failed update: $e');
    return IssueUpdateResult.failed;
  }
  if (issue != null && isDone(issue)) return IssueUpdateResult.done;
  return issue == null || issue.status == IssueStatus.fixed
      ? IssueUpdateResult.closedMeanwhile
      : IssueUpdateResult.failed;
}
