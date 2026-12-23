import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../auth/auth_controller.dart';
import '../../data/app_services.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../../models/issue.dart';
import 'report.dart';
import '../../routes.dart';
import '../../theme.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/gradient_app_bar.dart';
import '../../widgets/issue_type_icon.dart';
import '../../widgets/language_menu_button.dart';
import 'status_chip.dart';

/// S-7: the resident's own reports and their status (FR-7), from Firestore.
///
/// Read-only in Sprint 01: editing and deleting a report (FR-31) come in
/// M4 (SF-2 doc, section 10). The status of each report is the status of
/// its issue, read live, so it changes on screen when the crew plans or
/// fixes the issue.
class MyReportsScreen extends StatefulWidget {
  const MyReportsScreen({super.key});

  @override
  State<MyReportsScreen> createState() => _MyReportsScreenState();
}

class _MyReportsScreenState extends State<MyReportsScreen> {
  /// Created once: a new stream on every build would listen again each
  /// time the screen rebuilds.
  Stream<List<Report>>? _reports;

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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: GradientAppBar(
        title: Text(l10n.myReportsTitle),
        actions: const [LanguageMenuButton()],
      ),
      drawer: const AppDrawer(),
      // StreamBuilder rebuilds the list each time the stream sends a new
      // list (a new report, or "waiting to send" cleared).
      body: StreamBuilder<List<Report>>(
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
            return _Message(
              icon: Icons.inbox_outlined,
              text: l10n.noReportsYet,
            );
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final report in reports)
                // Stable key: each card keeps its own issue listener.
                _ReportCard(key: ValueKey(report.id), report: report),
            ],
          );
        },
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ElevatedButton.icon(
            onPressed: _openNewReport,
            icon: const Icon(Icons.add),
            label: Text(l10n.newReportTitle),
          ),
        ),
      ),
    );
  }
}

/// Empty list or load error: an icon and one line of text.
class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(height: 12),
            Text(
              text,
              style: theme.textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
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
  /// Day.month, like "12.11" in the wireframes.
  static final DateFormat _dateFormat = DateFormat('d.M');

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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final appColors = context.appColors;
    final muted = theme.colorScheme.onSurfaceVariant;
    final report = widget.report;

    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: appColors.tealTint,
          foregroundColor: appColors.onTealTint,
          child: Icon(report.type.icon),
        ),
        title: Text(
          report.type.label(l10n),
          style: theme.textTheme.titleMedium,
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // The resident's own text may be in another language than the
              // UI. It can be empty (the description is optional).
              if (report.description.isNotEmpty) ...[
                Text(
                  bidiIsolate(report.description),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
              ],
              // Wrap: the chip moves under the date at 130% text.
              Wrap(
                spacing: 12,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.calendar_today_outlined,
                        size: 18,
                        color: muted,
                      ),
                      const SizedBox(width: 4),
                      Text(_dateFormat.format(report.createdAt)),
                    ],
                  ),
                  if (report.waitingToSend)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.cloud_upload_outlined,
                          size: 18,
                          color: muted,
                        ),
                        const SizedBox(width: 4),
                        // Flexible: the text wraps instead of overflowing.
                        Flexible(child: Text(l10n.waitingToSend)),
                      ],
                    )
                  else
                    StreamBuilder<Issue?>(
                      stream: _issue,
                      builder: (context, snapshot) {
                        // No chip until the issue is read: better nothing
                        // than a wrong status.
                        final status = snapshot.data?.status;
                        return status == null
                            ? const SizedBox.shrink()
                            : StatusChip(status: status);
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
