import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/app_services.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/notice_box.dart';
import '../report/report_date_text.dart';
import 'problem_labels.dart';
import 'report_problem_sheet.dart';
import 'task_problem.dart';

/// On S-5, for an open task (SF-8, FR-22): the button "Can't be done now", or
/// the problem that was already reported and waits for the manager.
class TaskProblemCard extends StatefulWidget {
  const TaskProblemCard({super.key, required this.issueId});

  final String issueId;

  @override
  State<TaskProblemCard> createState() => _TaskProblemCardState();
}

class _TaskProblemCardState extends State<TaskProblemCard> {
  Stream<TaskProblem?>? _problem;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Created once: a new stream on every build would restart the listener.
    _problem ??= AppServices.of(context).problems?.watchProblem(widget.issueId);
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<TaskProblem?>(
    stream: _problem,
    builder: (context, snapshot) {
      if (_problem == null ||
          snapshot.connectionState == ConnectionState.waiting) {
        return const SizedBox.shrink();
      }
      final l10n = AppLocalizations.of(context);
      // After a load error the button stays: the server checks again.
      final problem = snapshot.data;
      final isOut = problem?.keepsOutOfRoute(DateTime.now()) ?? false;
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: isOut
              ? _Reported(problem: problem!)
              : SecondaryButton(
                  label: l10n.problemAction,
                  icon: Icons.report_problem_outlined,
                  onPressed: () =>
                      showReportProblemSheet(context, widget.issueId),
                ),
        ),
      );
    },
  );
}

class _Reported extends StatelessWidget {
  const _Reported({required this.problem});

  final TaskProblem problem;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final until = problem.postponedUntil;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(problem.reason.label(l10n), style: textTheme.titleMedium),
        ),
        if (problem.text case final text?) ...[
          const SizedBox(height: 4),
          Text(bidiIsolate(text), style: textTheme.bodyLarge),
        ],
        const SizedBox(height: 4),
        Text(
          reportDateText(l10n, problem.reportedAt),
          style: textTheme.bodyMedium,
        ),
        const SizedBox(height: 12),
        NoticeBox(
          icon: Icons.hourglass_empty,
          text: problem.state == ProblemState.postponed && until != null
              ? l10n.problemPostponedTo(problemDayText(l10n, until))
              : l10n.problemWaiting,
        ),
      ],
    );
  }
}

/// A day, with the digits 0-9 in every language.
String problemDayText(AppLocalizations l10n, DateTime day) =>
    (DateFormat.yMMMd(l10n.localeName)..useNativeDigits = false).format(day);
