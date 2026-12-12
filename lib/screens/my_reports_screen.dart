import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../data/mock_data.dart';
import '../l10n/app_localizations.dart';
import '../l10n/labels.dart';
import '../models/report.dart';
import '../routes.dart';
import '../theme.dart';
import '../widgets/app_drawer.dart';
import '../widgets/demo_snack_bar.dart';
import '../widgets/gradient_app_bar.dart';
import '../widgets/issue_type_icon.dart';
import '../widgets/language_menu_button.dart';
import '../widgets/status_chip.dart';

/// S-7: the resident's own reports and their status.
/// Reports with status "received" can be edited or deleted; later they are
/// locked because the crew is already working on them.
///
/// StatefulWidget: the list changes while the screen is open (delete, undo,
/// edit), so it lives in the State object and changes go through setState.
class MyReportsScreen extends StatefulWidget {
  const MyReportsScreen({super.key});

  @override
  State<MyReportsScreen> createState() => _MyReportsScreenState();
}

/// Actions in the overflow menu of an editable report.
enum _ReportAction { edit, delete }

class _MyReportsScreenState extends State<MyReportsScreen> {
  /// Day.month, like "12.11" in the wireframes.
  static final DateFormat _dateFormat = DateFormat('d.M');

  /// Prototype: our own in-memory copy of the mock reports. It resets when
  /// the screen is opened again.
  /// TODO(M3): Read the reports from Firestore with a listener instead.
  final List<Report> _reports = List.of(mockMyReports);

  void _openNewReport() {
    // Usually we came here from S-6, so just go back to it.
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      Navigator.pushReplacementNamed(context, AppRoutes.newReport);
    }
  }

  /// Opens S-6 in edit mode and waits for the result.
  /// pushNamed returns a Future that completes with the value given to
  /// Navigator.pop (or null when the user goes back without saving).
  Future<void> _editReport(Report report) async {
    final result = await Navigator.pushNamed(
      context,
      AppRoutes.newReport,
      arguments: report,
    );
    // After an await the screen may already be closed: check `mounted`
    // before using context or setState.
    if (!mounted || result is! Report) return;

    // TODO(M3): Save the change in a Firestore transaction that also updates
    // the merged issue: if the type changed, re-check the 30 m merge (the
    // report may need to leave its issue: reportersCount - 1, maybe a new
    // issue). Security rules: only the report owner, only while
    // status == received.
    setState(() {
      final index = _reports.indexWhere((r) => r.id == result.id);
      if (index != -1) _reports[index] = result;
    });
    showDemoSnackBar(context, AppLocalizations.of(context).changesSaved);
  }

  /// Asks for confirmation, removes the report and offers Undo.
  Future<void> _deleteReport(Report report) async {
    final l10n = AppLocalizations.of(context);
    // showDialog also returns a result: the value passed to Navigator.pop.
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.deleteReportTitle),
        content: Text(l10n.deleteReportMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(dialogContext).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.deleteAction),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final index = _reports.indexWhere((r) => r.id == report.id);
    if (index == -1) return;
    setState(() => _reports.removeAt(index));

    // TODO(M3): Delete in a Firestore transaction that also updates the
    // merged issue (reportersCount - 1; remove the issue if it was the only
    // report). Security rules: only the report owner, only while
    // status == received. Undo then means "do not commit yet" (delete after
    // the SnackBar closes) or re-create the report.
    showDemoSnackBar(
      context,
      l10n.reportDeleted,
      action: SnackBarAction(
        label: l10n.undo,
        onPressed: () => _undoDelete(report, index),
      ),
    );
  }

  void _undoDelete(Report report, int index) {
    // The SnackBar belongs to the ScaffoldMessenger above all routes, so
    // Undo can be tapped after S-7 was closed: then do nothing.
    if (!mounted) return;
    setState(() {
      // The list may be shorter now (another delete), so clamp the index.
      _reports.insert(index.clamp(0, _reports.length), report);
    });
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
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final report in _reports)
            _ReportCard(
              // Stable key: Flutter matches cards by id after delete/undo.
              key: ValueKey(report.id),
              report: report,
              dateText: _dateFormat.format(report.createdAt),
              onEdit: () => _editReport(report),
              onDelete: () => _deleteReport(report),
            ),
        ],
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

/// One report: type icon and name, description, date, status chip,
/// and either the actions menu (received) or a lock icon.
class _ReportCard extends StatelessWidget {
  const _ReportCard({
    super.key,
    required this.report,
    required this.dateText,
    required this.onEdit,
    required this.onDelete,
  });

  final Report report;
  final String dateText;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final appColors = context.appColors;
    final muted = theme.colorScheme.onSurfaceVariant;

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
              // The resident's own text may be in another language than the UI.
              Text(
                bidiIsolate(report.description),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 6),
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
                      Text(dateText),
                    ],
                  ),
                  StatusChip(status: report.status),
                ],
              ),
            ],
          ),
        ),
        trailing: report.isEditable
            ? PopupMenuButton<_ReportAction>(
                tooltip: l10n.reportActionsTooltip,
                icon: const Icon(Icons.more_vert),
                onSelected: (action) => switch (action) {
                  _ReportAction.edit => onEdit(),
                  _ReportAction.delete => onDelete(),
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: _ReportAction.edit,
                    child: _MenuRow(
                      icon: Icons.edit_outlined,
                      label: l10n.editAction,
                    ),
                  ),
                  PopupMenuItem(
                    value: _ReportAction.delete,
                    child: _MenuRow(
                      icon: Icons.delete_outline,
                      label: l10n.deleteAction,
                      color: theme.colorScheme.error,
                    ),
                  ),
                ],
              )
            // Locked: a tap (not only a long press) shows why.
            : Tooltip(
                message: l10n.reportLockedTooltip,
                triggerMode: TooltipTriggerMode.tap,
                child: SizedBox.square(
                  dimension: 48,
                  child: Icon(Icons.lock_outline, color: muted),
                ),
              ),
      ),
    );
  }
}

/// Icon + text row inside a popup menu item.
class _MenuRow extends StatelessWidget {
  const _MenuRow({required this.icon, required this.label, this.color});

  final IconData icon;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: color),
        const SizedBox(width: 12),
        Flexible(
          child: Text(label, style: TextStyle(color: color)),
        ),
      ],
    );
  }
}
