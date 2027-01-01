import 'package:material_ui/material_ui.dart';

import '../../auth/auth_controller.dart';
import '../../data/app_services.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../../models/issue.dart';
import '../../routes.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/notice_box.dart';
import 'problem_labels.dart';
import 'task_problem.dart';
import 'task_problem_card.dart' show problemDayText;

/// The decision of the manager about one problem (SF-8, FR-59, FR-60).
Future<void> showDecisionSheet(
  BuildContext context,
  TaskProblem problem,
  Issue issue,
) => showModalBottomSheet<void>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (_) => _DecisionSheet(
    problem: problem,
    issue: issue,
    messenger: ScaffoldMessenger.of(context),
  ),
);

class _DecisionSheet extends StatefulWidget {
  const _DecisionSheet({
    required this.problem,
    required this.issue,
    required this.messenger,
  });

  final TaskProblem problem;
  final Issue issue;
  final ScaffoldMessengerState messenger;

  @override
  State<_DecisionSheet> createState() => _DecisionSheetState();
}

class _DecisionSheetState extends State<_DecisionSheet> {
  /// The type of the decision that is being saved.
  Type? _saving;
  String? _error;

  Future<void> _decide(ProblemDecision decision, String message) async {
    final managerId = AuthScope.read(context).user?.uid;
    if (_saving != null || managerId == null) return;
    final l10n = AppLocalizations.of(context);
    final problems = AppServices.of(context).problems!;
    setState(() {
      _saving = decision.runtimeType;
      _error = null;
    });
    final DecisionOutcome outcome;
    try {
      outcome = await problems.decide(
        widget.problem,
        decision,
        managerId: managerId,
      );
    } catch (e) {
      // No connection, no answer, or refused by the rules.
      debugPrint('Decision not confirmed: $e');
      if (!mounted) return;
      setState(() {
        _saving = null;
        _error = l10n.decisionNotConfirmed;
      });
      return;
    }
    widget.messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(switch (outcome) {
            DecisionOutcome.done => message,
            DecisionOutcome.changedMeanwhile => l10n.decisionChangedMeanwhile,
            DecisionOutcome.issueClosed => l10n.issueClosedMeanwhile,
          }),
        ),
      );
    if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) {
      Navigator.pop(context);
    }
  }

  Future<void> _postpone() async {
    final l10n = AppLocalizations.of(context);
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    final day = await showDatePicker(
      context: context,
      initialDate: tomorrow,
      firstDate: tomorrow,
      lastDate: DateTime(now.year, now.month, now.day + 365),
      helpText: l10n.decisionPostponeTitle,
    );
    if (day == null || !mounted) return;
    await _decide(
      Postpone(day),
      l10n.problemPostponedTo(problemDayText(l10n, day)),
    );
  }

  Future<void> _closeWithoutRepair() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(l10n.decisionNoRepairTitle),
        content: Text(l10n.decisionNoRepairText),
        actions: [
          TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.decisionNoRepairConfirm),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _decide(const CloseWithoutRepair(), l10n.decisionNoRepairDone);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final isIdle = _saving == null;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              header: true,
              child: Text(
                widget.issue.type.label(l10n),
                style: textTheme.titleLarge,
              ),
            ),
            const SizedBox(height: 4),
            Text(widget.problem.reason.label(l10n), style: textTheme.bodyLarge),
            const SizedBox(height: 16),
            SecondaryButton(
              label: l10n.decisionRoute,
              icon: Icons.route,
              isLoading: _saving == BackToRoute,
              onPressed: isIdle
                  ? () => _decide(const BackToRoute(), l10n.decisionRouteDone)
                  : null,
            ),
            const SizedBox(height: 10),
            SecondaryButton(
              label: l10n.decisionPostpone,
              icon: Icons.event_outlined,
              isLoading: _saving == Postpone,
              onPressed: isIdle ? _postpone : null,
            ),
            const SizedBox(height: 10),
            SecondaryButton(
              label: l10n.decisionNoRepair,
              icon: Icons.fact_check_outlined,
              isLoading: _saving == CloseWithoutRepair,
              onPressed: isIdle ? _closeWithoutRepair : null,
            ),
            if (_error case final error?) ...[
              const SizedBox(height: 12),
              Semantics(
                liveRegion: true,
                child: NoticeBox(
                  icon: Icons.cloud_off,
                  text: error,
                  needsAttention: true,
                ),
              ),
            ],
            const SizedBox(height: 10),
            TextButton.icon(
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: isIdle
                  ? () {
                      final navigator = Navigator.of(context)..pop();
                      navigator.pushNamed(
                        AppRoutes.taskDetails,
                        arguments: widget.issue.id,
                      );
                    }
                  : null,
              icon: const Icon(Icons.open_in_new),
              label: Text(l10n.taskDetailsTitle),
            ),
          ],
        ),
      ),
    );
  }
}
