// How a change by the manager ends (SF-17, FR-68; also "urgent", FR-25).

import 'dart:async';

import 'package:citylens_ai/features/ops_room/issue_update.dart';
import 'package:citylens_ai/models/issue.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ops_logic_test.dart' show issue;

void main() {
  Future<IssueUpdateResult> run(
    Future<void> Function() write, {
    IssueStatus? now = IssueStatus.received,
    Future<Issue?> Function()? read,
  }) => runIssueUpdate(
    write: write,
    read: read ?? () async => now == null ? null : issue('x', status: now),
    isDone: (issue) => issue.status == IssueStatus.planned,
    timeout: const Duration(milliseconds: 20),
  );
  Future<void> refused() async => throw StateError('permission-denied');

  test('saved', () async {
    expect(await run(() async {}), IssueUpdateResult.done);
  });

  test('no connection: does not wait for the server', () async {
    final server = Completer<void>();
    expect(await run(() => server.future), IssueUpdateResult.waiting);
    // A late refusal must not become an unhandled error.
    server.completeError(StateError('permission-denied'));
    await Future<void>.delayed(Duration.zero);
  });

  test('refused, but the issue is already as asked: no error', () async {
    expect(
      await run(refused, now: IssueStatus.planned),
      IssueUpdateResult.done,
    );
  });

  test('refused because the issue was closed or removed', () async {
    expect(
      await run(refused, now: IssueStatus.fixed),
      IssueUpdateResult.closedMeanwhile,
    );
    expect(await run(refused, now: null), IssueUpdateResult.closedMeanwhile);
  });

  test('refused for another reason, or the issue cannot be read', () async {
    expect(await run(refused), IssueUpdateResult.failed);
    expect(
      await run(refused, read: () async => throw StateError('offline')),
      IssueUpdateResult.failed,
    );
    expect(
      await run(refused, read: () => Completer<Issue?>().future),
      IssueUpdateResult.failed,
    );
  });
}
