import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../auth/auth_controller.dart';
import '../../data/app_services.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../../models/issue.dart';
import '../../models/photo.dart';
import '../../theme.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/issue_type_icon.dart';
import '../../widgets/notice_box.dart';
import '../close_task/issue_photos.dart' show PhotoImage, PhotoNote;
import '../ops_room/status_section_header.dart';
import '../ops_room/urgent_badge.dart';
import '../report/report_date_text.dart';
import '../staff/staff_repository.dart';
import 'decision_sheet.dart';
import 'problem_labels.dart';
import 'task_problem.dart';
import 'task_problem_card.dart' show problemDayText;

/// "Needs a decision", at the top of the tab "Status and tasks" of S-8 (SF-8,
/// FR-47): the open tasks that a worker could not do, then the postponed ones.
/// Not there at all when there is nothing to decide.
class NeedsDecisionSection extends StatefulWidget {
  const NeedsDecisionSection({super.key, required this.issues});

  /// All issues of the ops room.
  final List<Issue> issues;

  @override
  State<NeedsDecisionSection> createState() => _NeedsDecisionSectionState();
}

class _NeedsDecisionSectionState extends State<NeedsDecisionSection> {
  StreamSubscription<List<TaskProblem>>? _problemsSubscription;
  StreamSubscription<List<StaffMember>>? _staffSubscription;
  List<TaskProblem> _problems = const [];
  Map<String, String> _names = const {};
  bool _failed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_problemsSubscription != null) return;
    final services = AppServices.of(context);
    _problemsSubscription = services.problems?.watchUndecided().listen(
      (problems) => setState(() {
        _problems = problems;
        _failed = false;
        if (problems.isNotEmpty) _readNames(services.staff);
      }),
      onError: (Object e) {
        debugPrint('Problems not loaded: $e');
        setState(() => _failed = true);
      },
    );
  }

  /// Also workers who were removed: their name stays in the list (SF-21).
  void _readNames(StaffRepository? staff) =>
      _staffSubscription ??= staff?.watchCrew().listen(
        (crew) => setState(
          () => _names = {for (final member in crew) member.uid: member.title},
        ),
        onError: (Object e) => debugPrint('Names not loaded: $e'),
      );

  @override
  void dispose() {
    unawaited(_problemsSubscription?.cancel());
    unawaited(_staffSubscription?.cancel());
    super.dispose();
  }

  String _nameOf(AppLocalizations l10n, String uid) =>
      uid == AuthScope.read(context).user?.uid
      ? l10n.problemByYou
      : _names[uid] ?? l10n.roleCrew;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (_failed) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: NoticeBox(
          icon: Icons.cloud_off,
          text: l10n.problemsLoadError,
          needsAttention: true,
        ),
      );
    }
    final entries = undecidedTasks(_problems, widget.issues, DateTime.now());
    if (entries.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          StatusSectionHeader(
            title: l10n.sectionNeedsDecision,
            count: entries
                .where((entry) => entry.$1.state == ProblemState.waiting)
                .length,
            colors: context.appColors.statusPlanned,
            hint: l10n.sectionNeedsDecisionHint,
          ),
          const SizedBox(height: 4),
          for (final (problem, issue) in entries)
            _ProblemCard(
              key: ValueKey('problem-${issue.id}'),
              problem: problem,
              issue: issue,
              name: _nameOf(l10n, problem.reportedBy),
            ),
        ],
      ),
    );
  }
}

/// The problems that keep an open issue out of the routes: first those without
/// a decision (urgent first, then the oldest), then the postponed ones by day.
List<(TaskProblem, Issue)> undecidedTasks(
  Iterable<TaskProblem> problems,
  Iterable<Issue> issues,
  DateTime now,
) {
  final open = {
    for (final issue in issues)
      if (issue.status != IssueStatus.fixed) issue.id: issue,
  };
  return [
    for (final problem in problems)
      if (problem.keepsOutOfRoute(now))
        if (open[problem.issueId] case final issue?) (problem, issue),
  ]..sort((a, b) {
    final aWaits = a.$1.state == ProblemState.waiting;
    final bWaits = b.$1.state == ProblemState.waiting;
    if (aWaits != bWaits) return aWaits ? -1 : 1;
    if (aWaits && a.$2.isUrgent != b.$2.isUrgent) return a.$2.isUrgent ? -1 : 1;
    return aWaits
        ? a.$1.reportedAt.compareTo(b.$1.reportedAt)
        : a.$1.postponedUntil!.compareTo(b.$1.postponedUntil!);
  });
}

class _ProblemCard extends StatelessWidget {
  const _ProblemCard({
    super.key,
    required this.problem,
    required this.issue,
    required this.name,
  });

  final TaskProblem problem;
  final Issue issue;
  final String name;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final until = problem.postponedUntil;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Icon(issue.type.icon, color: theme.colorScheme.primary),
                Text(issue.type.label(l10n), style: textTheme.titleMedium),
                if (issue.isUrgent) const UrgentBadge(),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              problem.reason.label(l10n),
              style: textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            if (problem.text case final text?)
              Text(bidiIsolate(text), style: textTheme.bodyLarge),
            const SizedBox(height: 4),
            Text(
              '${bidiIsolate(name)} · ${reportDateText(l10n, problem.reportedAt)}',
              style: textTheme.bodyMedium?.copyWith(
                color: context.appColors.mutedText,
              ),
            ),
            if (problem.state == ProblemState.postponed && until != null) ...[
              const SizedBox(height: 8),
              NoticeBox(
                icon: Icons.event_outlined,
                text: l10n.problemPostponedTo(problemDayText(l10n, until)),
              ),
            ],
            if (problem.photoId case final photoId?) ...[
              const SizedBox(height: 12),
              _ProblemPhoto(key: ValueKey(photoId), photoId: photoId),
            ],
            const SizedBox(height: 12),
            SecondaryButton(
              label: l10n.problemDecide,
              icon: Icons.rule,
              onPressed: () => showDecisionSheet(context, problem, issue),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProblemPhoto extends StatefulWidget {
  const _ProblemPhoto({super.key, required this.photoId});

  final String photoId;

  @override
  State<_ProblemPhoto> createState() => _ProblemPhotoState();
}

class _ProblemPhotoState extends State<_ProblemPhoto> {
  Future<Photo?>? _photo;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _photo ??= AppServices.of(context).issues.getPhoto(widget.photoId);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Photo?>(
    future: _photo,
    builder: (context, snapshot) {
      final l10n = AppLocalizations.of(context);
      if (snapshot.connectionState != ConnectionState.done) {
        return const SizedBox(
          height: 160,
          child: Center(child: CircularProgressIndicator()),
        );
      }
      final photo = snapshot.data;
      return photo == null
          ? PhotoNote(l10n.originalPhotoLoadError)
          : PhotoImage(jpeg: photo.jpeg, label: l10n.problemPhoto, height: 160);
    },
  );
}
