import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/app_services.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../../models/issue.dart';
import '../../routes.dart';
import '../../theme.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/issue_type_icon.dart';
import '../../widgets/severity_label.dart';
import '../priority/priority_line.dart';
import '../close_task/issue_photos.dart';
import '../close_task/repair_check_card.dart';
import '../close_task/resident_texts.dart';
import '../report/status_chip.dart';
import 'issue_card.dart' show reportersText;
import 'issue_update.dart';
import 'urgent_badge.dart';

/// The short card after tapping an issue on the live map or in the list:
/// plan it or take it back (FR-68), mark or cancel "urgent" (FR-25), and open
/// the task details (S-5).
///
/// [live] is the newest list of the ops room: when the issue changes while
/// the sheet is open (the crew closes it), the sheet changes too.
Future<void> showIssueActionSheet(
  BuildContext context,
  Issue issue, {
  required ValueListenable<List<Issue>> live,
}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) => _IssueActionSheet(
      issue: issue,
      live: live,
      // The screen's context: it stays valid after the sheet closes.
      screenContext: context,
    ),
  );
}

enum _Action { plan, urgent }

class _IssueActionSheet extends StatefulWidget {
  const _IssueActionSheet({
    required this.issue,
    required this.live,
    required this.screenContext,
  });

  final Issue issue;
  final ValueListenable<List<Issue>> live;
  final BuildContext screenContext;

  @override
  State<_IssueActionSheet> createState() => _IssueActionSheetState();
}

class _IssueActionSheetState extends State<_IssueActionSheet> {
  late Issue _issue = widget.issue;

  /// Read once, when the sheet opens, for the photos (FR-76).
  Future<List<IssueReport>>? _reports;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reports ??= AppServices.of(context).issues.getIssueReports(_issue.id);
  }

  /// The button that is waiting for an answer.
  _Action? _saving;

  @override
  void initState() {
    super.initState();
    widget.live.addListener(_onLiveIssues);
  }

  @override
  void dispose() {
    widget.live.removeListener(_onLiveIssues);
    super.dispose();
  }

  void _onLiveIssues() {
    // While saving, the phone already shows the new value: the button would
    // turn into its opposite for a moment, before the sheet closes.
    if (_saving != null) return;
    for (final issue in widget.live.value) {
      if (issue.id == _issue.id) setState(() => _issue = issue);
    }
  }

  // The buttons pass the value that their text promises. Asking for "the
  // opposite of now" would undo a change that another manager made a moment
  // before the tap.

  void _setUrgent(bool urgent) {
    final l10n = AppLocalizations.of(context);
    final issues = AppServices.of(context).issues;
    _save(
      _Action.urgent,
      write: () => issues.setUrgent(_issue.id, urgent: urgent),
      isDone: (issue) => issue.isUrgent == urgent,
      message: urgent ? l10n.markedUrgent : l10n.urgentCancelled,
    );
  }

  void _setPlanned(bool planned) {
    final l10n = AppLocalizations.of(context);
    final issues = AppServices.of(context).issues;
    _save(
      _Action.plan,
      write: () => issues.setPlanned(_issue.id, planned: planned),
      isDone: (issue) =>
          issue.status ==
          (planned ? IssueStatus.planned : IssueStatus.received),
      message: planned ? l10n.markedPlanned : l10n.unplanned,
    );
  }

  Future<void> _save(
    _Action action, {
    required Future<void> Function() write,
    required bool Function(Issue) isDone,
    required String message,
  }) async {
    // A second quick tap can arrive before the button is disabled.
    if (_saving != null) return;
    final l10n = AppLocalizations.of(context);
    final issues = AppServices.of(context).issues;
    final messenger = ScaffoldMessenger.of(widget.screenContext);
    final navigator = Navigator.of(context);

    setState(() => _saving = action);
    final result = await runIssueUpdate(
      write: write,
      read: () => issues.getIssue(_issue.id),
      isDone: isDone,
    );
    messenger.showSnackBar(
      SnackBar(
        content: Text(switch (result) {
          IssueUpdateResult.done => message,
          IssueUpdateResult.waiting => l10n.updateWaiting,
          IssueUpdateResult.closedMeanwhile => l10n.issueClosedMeanwhile,
          IssueUpdateResult.failed => l10n.urgentFailed,
        }),
      ),
    );
    // The manager may have closed the sheet while it was saving (it can still
    // be sliding out); a pop now would close the screen below it.
    if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? false)) return;
    if (result == IssueUpdateResult.failed) {
      // Stay open, so the manager can try again.
      setState(() => _saving = null);
      _onLiveIssues();
    } else {
      navigator.pop();
    }
  }

  void _openDetails() {
    Navigator.pop(context);
    Navigator.pushNamed(
      widget.screenContext,
      AppRoutes.taskDetails,
      arguments: _issue.id,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.appColors;
    final issue = _issue;
    final languageCode = Localizations.localeOf(context).languageCode;
    final isOpen = issue.status != IssueStatus.fixed;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: colors.calmTint,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: colors.calmAccent),
                  ),
                  child: Icon(issue.type.icon, color: colors.onCalmTint),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    issue.type.label(l10n),
                    style: theme.textTheme.titleLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SeverityLabel(severity: issue.severity),
                StatusChip(status: issue.status, noRepair: issue.noRepair),
                if (issue.isUrgent) const UrgentBadge(),
              ],
            ),
            // The priority line already counts the reporters.
            if (!isOpen || issue.place != null) ...[
              const SizedBox(height: 8),
              Text(
                reportersText(l10n, issue),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.mutedText,
                ),
              ),
            ],
            // SF-3, FR-41: why this issue has its priority. Open ones only.
            if (isOpen) ...[
              const SizedBox(height: 8),
              IssuePriorityLine(issue: issue),
            ],
            const SizedBox(height: 8),
            Text(
              bidiIsolate(issue.descriptionFor(languageCode)),
              style: theme.textTheme.bodyLarge,
            ),
            const SizedBox(height: 12),
            IssuePhotos(issue: issue, reports: _reports, height: 160),
            // Closed without a repair (SF-8): there was nothing to check.
            if (!isOpen && !issue.noRepair) ...[
              const SizedBox(height: 12),
              RepairCheckCard(issueId: issue.id),
            ],
            const SizedBox(height: 16),
            // Only open issues can be planned or urgent: a fixed one is done.
            if (isOpen) ...[
              SecondaryButton(
                label: issue.status == IssueStatus.received
                    ? l10n.markPlannedAction
                    : l10n.unplanAction,
                icon: issue.status == IssueStatus.received
                    ? Icons.assignment_turned_in_outlined
                    : Icons.undo,
                isLoading: _saving == _Action.plan,
                onPressed: _saving == null
                    ? () => _setPlanned(issue.status == IssueStatus.received)
                    : null,
              ),
              const SizedBox(height: 10),
              SecondaryButton(
                label: issue.isUrgent
                    ? l10n.cancelUrgentAction
                    : l10n.markUrgentAction,
                icon: issue.isUrgent
                    ? Icons.remove_circle_outline
                    : Icons.priority_high,
                isLoading: _saving == _Action.urgent,
                onPressed: _saving == null
                    ? () => _setUrgent(!issue.isUrgent)
                    : null,
              ),
              const SizedBox(height: 10),
            ],
            PrimaryButton(
              label: l10n.taskDetailsTitle,
              icon: Icons.open_in_new,
              onPressed: _saving == null ? _openDetails : null,
            ),
          ],
        ),
      ),
    );
  }
}
