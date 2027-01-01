import 'dart:async';

import 'package:flutter/foundation.dart' show mergeSort;
import 'package:material_ui/material_ui.dart';

import '../../auth/auth_controller.dart';
import '../../data/app_services.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../../models/issue.dart';
import '../appearance/appearance_button.dart';
import '../village_map/seen_repository.dart';
import 'report.dart';
import 'report_date_text.dart';
import '../../routes.dart';
import '../../theme.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/demo_snack_bar.dart';
import '../../widgets/message_card.dart';
import '../../widgets/plain_header.dart';
import '../../widgets/issue_type_icon.dart';
import '../../widgets/language_menu_button.dart';
import 'status_chip.dart';

/// S-7: the resident's own reports and their status (FR-7), from Firestore.
///
/// The status of each report is the status of its issue, read live, so it
/// changes on screen when the crew plans or fixes the issue. While it is
/// "received" the resident can edit the report (SF-19, FR-31). There is no
/// delete: the security rules alone cannot make it safe.
class MyReportsScreen extends StatefulWidget {
  const MyReportsScreen({super.key});

  @override
  State<MyReportsScreen> createState() => _MyReportsScreenState();
}

class _MyReportsScreenState extends State<MyReportsScreen> {
  /// Created once: a new stream on every build would listen again each
  /// time the screen rebuilds.
  Stream<List<Report>>? _reports;

  /// Issues marked "I see it too" on the village map (SF-22, FR-34).
  StreamSubscription<List<SeenIssue>>? _seenSubscription;
  List<SeenIssue> _seen = const [];

  /// The issues of the message that opened this screen (SF-23).
  Set<String> _news = const {};

  /// Back in the app, maybe on another day: "today" has to be right.
  late final AppLifecycleListener _lifecycle = AppLifecycleListener(
    onResume: () => setState(() {}),
  );

  @override
  void initState() {
    super.initState();
    _lifecycle; // late: created at the first use
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    unawaited(_seenSubscription?.cancel());
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // S-7 opens only for a signed-in resident (the route guard, FR-3).
    if (_reports != null) return;
    if (ModalRoute.of(context)?.settings.arguments case final Set<String> ids) {
      _news = ids;
    }
    final services = AppServices.of(context);
    final uid = AuthScope.read(context).user!.uid;
    _reports = services.reports.watchMyReports(uid);
    _seenSubscription = services.seen
        ?.watchSeen(uid)
        .listen(
          (seen) => setState(() => _seen = seen),
          // The reports themselves must still show.
          onError: (Object e) => debugPrint('"Me too" was not read: $e'),
        );
  }

  /// The reports and the "me too" issues in one list, the newest first. When
  /// the resident also reported such an issue, only the report shows.
  List<(DateTime, Object)> _entries(List<Report> reports) {
    final reported = {for (final report in reports) report.issueId};
    final entries = <(DateTime, Object)>[
      for (final report in reports) (report.createdAt, report),
      for (final seen in _seen)
        if (!reported.contains(seen.issueId)) (seen.day, seen),
    ];
    // mergeSort keeps the order of the repository for equal times.
    mergeSort(
      entries,
      compare: (a, b) {
        final news = (_isNews(b.$2) ? 1 : 0) - (_isNews(a.$2) ? 1 : 0);
        return news != 0 ? news : b.$1.compareTo(a.$1);
      },
    );
    return entries;
  }

  /// The message about a changed status opened this screen for this entry
  /// (SF-23). Such entries come first, with a stronger border.
  bool _isNews(Object entry) => _news.contains(switch (entry) {
    Report(:final issueId) || SeenIssue(:final issueId) => issueId,
    _ => null,
  });

  void _openNewReport() {
    // Usually we came here from S-6, so just go back to it.
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      Navigator.pushReplacementNamed(context, AppRoutes.newReport);
    }
  }

  /// StreamBuilder rebuilds the list each time the stream sends a new list
  /// (a new report, or "waiting to send" cleared).
  Widget _list(AppLocalizations l10n) => StreamBuilder<List<Report>>(
    stream: _reports,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return _Message(
          icon: Icons.cloud_off_outlined,
          text: l10n.reportsLoadError,
        );
      }
      final reports = snapshot.data;
      if (reports == null) {
        return const Center(child: CircularProgressIndicator());
      }
      final entries = _entries(reports);
      if (entries.isEmpty) {
        return _Message(icon: Icons.inbox_outlined, text: l10n.noReportsYet);
      }
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        // Stable keys: each card keeps its own issue listener.
        children: [
          for (final entry in entries)
            switch (entry) {
              (_, final Report report) => _ReportCard(
                key: ValueKey(report.id),
                report: report,
                isNews: _isNews(report),
              ),
              (_, final SeenIssue seen) => _SeenCard(
                key: ValueKey('seen-${seen.issueId}'),
                seen: seen,
                isNews: _isNews(seen),
              ),
              _ => const SizedBox.shrink(),
            },
        ],
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      drawer: const AppDrawer(),
      body: Column(
        children: [
          PlainHeader(
            title: l10n.myReportsTitle,
            leading: const DrawerButton(),
            actions: const [
              AppearanceButton(),
              LanguageMenuButton(iconOnly: true),
            ],
          ),
          Expanded(child: _list(l10n)),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: PrimaryButton(
            onPressed: _openNewReport,
            icon: Icons.add_a_photo_outlined,
            label: l10n.newReportTitle,
          ),
        ),
      ),
    );
  }
}

/// Empty list or load error, in the middle of the screen. It scrolls when
/// large text does not fit.
class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: MessageCard(icon: icon, title: text),
    ),
  );
}

/// One report: type icon and name, description, date, and the status of
/// its issue (or "waiting to send" while it is only on this device).
class _ReportCard extends StatefulWidget {
  const _ReportCard({super.key, required this.report, required this.isNews});

  final Report report;
  final bool isNews;

  @override
  State<_ReportCard> createState() => _ReportCardState();
}

class _ReportCardState extends State<_ReportCard> {
  Stream<Issue?>? _issue;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _issue ??= AppServices.of(context).issues.watchIssue(widget.report.issueId);
  }

  /// A report that waited on the phone can join another issue when it is sent
  /// (SF-9): from then on, show the status of that issue.
  @override
  void didUpdateWidget(_ReportCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final issueId = widget.report.issueId;
    if (issueId == oldWidget.report.issueId) return;
    _issue = AppServices.of(context).issues.watchIssue(issueId);
  }

  Future<void> _edit() async {
    final l10n = AppLocalizations.of(context);
    final saved = await Navigator.pushNamed(
      context,
      AppRoutes.newReport,
      arguments: widget.report,
    );
    if (saved == true && mounted) showDemoSnackBar(context, l10n.changesSaved);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final report = widget.report;

    return Card(
      shape: _newsShape(context, isNews: widget.isNews),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _CardHeader(
              type: report.type,
              date: reportDateText(l10n, report.createdAt),
            ),
            // The resident's own text may be in another language than the
            // UI. It can be empty (the description is optional).
            if (report.description.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                bidiIsolate(report.description),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium,
              ),
            ],
            if (report.waitingToSend)
              const _ChipRow(
                child: _SmallChip(icon: Icons.cloud_upload_outlined),
              )
            else
              StreamBuilder<Issue?>(
                stream: _issue,
                builder: (context, snapshot) {
                  // No chip until the issue is read: better nothing than a
                  // wrong status.
                  final status = snapshot.data?.status;
                  final noRepair = snapshot.data?.noRepair ?? false;
                  return status == null
                      ? const SizedBox.shrink()
                      : _ChipRow(
                          action: status == IssueStatus.received
                              ? TextButton.icon(
                                  onPressed: _edit,
                                  icon: const Icon(Icons.edit_outlined),
                                  label: Text(l10n.editAction),
                                )
                              : _Lock(
                                  isFixed: status == IssueStatus.fixed,
                                  noRepair: noRepair,
                                ),
                          child: StatusChip(status: status, noRepair: noRepair),
                        );
                },
              ),
          ],
        ),
      ),
    );
  }
}

/// The border of a card that a message about a new status opened (SF-23).
ShapeBorder? _newsShape(BuildContext context, {required bool isNews}) => isNews
    ? RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: Theme.of(context).colorScheme.primary,
          width: 2,
        ),
      )
    : null;

/// The icon and the name of the type, and the date.
class _CardHeader extends StatelessWidget {
  const _CardHeader({required this.type, required this.date});

  final IssueType type;
  final String date;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.appColors;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: colors.calmTint,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: colors.calmAccent),
          ),
          child: Icon(type.icon, color: colors.onCalmTint),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                type.label(AppLocalizations.of(context)),
                style: textTheme.titleMedium,
              ),
              Text(
                date,
                style: textTheme.bodyMedium?.copyWith(color: colors.mutedText),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// An issue that the resident marked "I see it too" on the village map
/// (SF-22, FR-34): the type and the live status of the issue, with the label
/// "Me too". It has no text or photo of the resident, and nothing to edit.
class _SeenCard extends StatefulWidget {
  const _SeenCard({super.key, required this.seen, required this.isNews});

  final SeenIssue seen;
  final bool isNews;

  @override
  State<_SeenCard> createState() => _SeenCardState();
}

class _SeenCardState extends State<_SeenCard> {
  Stream<Issue?>? _issue;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _issue ??= AppServices.of(context).issues.watchIssue(widget.seen.issueId);
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<Issue?>(
    stream: _issue,
    builder: (context, snapshot) {
      // The type is known only from the issue.
      final issue = snapshot.data;
      if (issue == null) return const SizedBox.shrink();
      final l10n = AppLocalizations.of(context);
      return Card(
        shape: _newsShape(context, isNews: widget.isNews),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _CardHeader(
                type: issue.type,
                date: reportDayText(l10n, widget.seen.day),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  StatusChip(status: issue.status, noRepair: issue.noRepair),
                  const _SmallChip(
                    icon: Icons.visibility_outlined,
                    isMeToo: true,
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// The chip at the start of its own line, only as wide as its text, and what
/// can be done with the report at the end.
class _ChipRow extends StatelessWidget {
  const _ChipRow({required this.child, this.action});

  final Widget child;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: action == null
        ? Align(alignment: AlignmentDirectional.centerStart, child: child)
        : Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [child, action!],
          ),
  );
}

/// The report cannot be edited any more. A tap says why.
class _Lock extends StatelessWidget {
  const _Lock({required this.isFixed, required this.noRepair});

  final bool isFixed;
  final bool noRepair;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Tooltip(
      message: noRepair
          ? l10n.reportNoRepairTooltip
          : isFixed
          ? l10n.reportFixedTooltip
          : l10n.reportLockedTooltip,
      triggerMode: TooltipTriggerMode.tap,
      showDuration: const Duration(seconds: 4),
      child: SizedBox.square(
        dimension: 48,
        child: Icon(Icons.lock_outline, color: context.appColors.mutedText),
      ),
    );
  }
}

/// "Waiting to send" (the report is only on this phone) or "Me too". Same
/// shape as [StatusChip], with an icon instead of the dot.
class _SmallChip extends StatelessWidget {
  const _SmallChip({required this.icon, this.isMeToo = false});

  final IconData icon;
  final bool isMeToo;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;
    final (background, ink, border) = isMeToo
        ? (colors.calmTint, colors.onCalmTint, colors.calmAccent)
        : (colors.urgentBadge, colors.onUrgentBadge, colors.urgentAccent);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: ShapeDecoration(
        color: background,
        shape: StadiumBorder(side: BorderSide(color: border)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: ink),
          const SizedBox(width: 6),
          // Flexible: the text wraps instead of overflowing.
          Flexible(
            child: Text(
              isMeToo ? l10n.meTooLabel : l10n.waitingToSend,
              style: Theme.of(context).textTheme.labelLarge
                  ?.copyWith(color: ink, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
