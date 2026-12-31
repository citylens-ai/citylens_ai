import 'package:material_ui/material_ui.dart';

import '../../auth/auth_controller.dart';
import '../../data/app_services.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../../models/issue.dart';
import '../appearance/appearance_button.dart';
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
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // S-7 opens only for a signed-in resident (the route guard, FR-3).
    _reports ??= AppServices.of(context).reports
        .watchMyReports(AuthScope.read(context).user!.uid);
  }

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
      if (reports.isEmpty) {
        return _Message(icon: Icons.inbox_outlined, text: l10n.noReportsYet);
      }
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        children: [
          for (final report in reports)
            // Stable key: each card keeps its own issue listener.
            _ReportCard(key: ValueKey(report.id), report: report),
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
  const _ReportCard({super.key, required this.report});

  final Report report;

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
    final colors = context.appColors;
    final report = widget.report;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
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
                  child: Icon(report.type.icon, color: colors.onCalmTint),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        report.type.label(l10n),
                        style: theme.textTheme.titleMedium,
                      ),
                      Text(
                        reportDateText(l10n, report.createdAt),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.mutedText,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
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
              const _ChipRow(child: _WaitingChip())
            else
              StreamBuilder<Issue?>(
                stream: _issue,
                builder: (context, snapshot) {
                  // No chip until the issue is read: better nothing than a
                  // wrong status.
                  final status = snapshot.data?.status;
                  return status == null
                      ? const SizedBox.shrink()
                      : _ChipRow(
                          action: status == IssueStatus.received
                              ? TextButton.icon(
                                  onPressed: _edit,
                                  icon: const Icon(Icons.edit_outlined),
                                  label: Text(l10n.editAction),
                                )
                              : _Lock(isFixed: status == IssueStatus.fixed),
                          child: StatusChip(status: status),
                        );
                },
              ),
          ],
        ),
      ),
    );
  }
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
  const _Lock({required this.isFixed});

  final bool isFixed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Tooltip(
      message: isFixed ? l10n.reportFixedTooltip : l10n.reportLockedTooltip,
      triggerMode: TooltipTriggerMode.tap,
      showDuration: const Duration(seconds: 4),
      child: SizedBox.square(
        dimension: 48,
        child: Icon(Icons.lock_outline, color: context.appColors.mutedText),
      ),
    );
  }
}

/// "Waiting to send": the report is only on this phone. Same shape as
/// [StatusChip], with a cloud instead of the dot.
class _WaitingChip extends StatelessWidget {
  const _WaitingChip();

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: ShapeDecoration(
        color: colors.urgentBadge,
        shape: StadiumBorder(side: BorderSide(color: colors.urgentAccent)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.cloud_upload_outlined,
            size: 18,
            color: colors.onUrgentBadge,
          ),
          const SizedBox(width: 6),
          // Flexible: the text wraps instead of overflowing.
          Flexible(
            child: Text(
              AppLocalizations.of(context).waitingToSend,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: colors.onUrgentBadge,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
