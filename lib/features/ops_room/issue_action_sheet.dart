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
import '../report/status_chip.dart';
import 'issue_card.dart' show reportersText;
import 'urgent_badge.dart';

/// The short card after tapping an issue on the live map or in the list:
/// mark or cancel "urgent" (FR-25) and open the task details (S-5).
Future<void> showIssueActionSheet(BuildContext context, Issue issue) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) => _IssueActionSheet(
      issue: issue,
      // The screen's context: it stays valid after the sheet closes.
      screenContext: context,
    ),
  );
}

class _IssueActionSheet extends StatefulWidget {
  const _IssueActionSheet({required this.issue, required this.screenContext});

  final Issue issue;
  final BuildContext screenContext;

  @override
  State<_IssueActionSheet> createState() => _IssueActionSheetState();
}

class _IssueActionSheetState extends State<_IssueActionSheet> {
  bool _saving = false;

  Future<void> _toggleUrgent() async {
    final l10n = AppLocalizations.of(context);
    final issues = AppServices.of(context).issues;
    final messenger = ScaffoldMessenger.of(widget.screenContext);
    final navigator = Navigator.of(context);
    final urgent = !widget.issue.isUrgent;

    setState(() => _saving = true);
    try {
      await issues.setUrgent(widget.issue.id, urgent: urgent);
    } catch (e) {
      debugPrint('Urgent change of ${widget.issue.id} failed: $e');
      if (mounted) setState(() => _saving = false);
      messenger.showSnackBar(SnackBar(content: Text(l10n.urgentFailed)));
      return;
    }
    navigator.pop();
    messenger.showSnackBar(
      SnackBar(
        content: Text(urgent ? l10n.markedUrgent : l10n.urgentCancelled),
      ),
    );
  }

  void _openDetails() {
    Navigator.pop(context);
    Navigator.pushNamed(
      widget.screenContext,
      AppRoutes.taskDetails,
      arguments: widget.issue.id,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.appColors;
    final issue = widget.issue;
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
                StatusChip(status: issue.status),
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
            const SizedBox(height: 16),
            // Only open issues can be urgent: a fixed one is not routed.
            if (isOpen) ...[
              SecondaryButton(
                label: issue.isUrgent
                    ? l10n.cancelUrgentAction
                    : l10n.markUrgentAction,
                icon: issue.isUrgent
                    ? Icons.remove_circle_outline
                    : Icons.priority_high,
                isLoading: _saving,
                onPressed: _toggleUrgent,
              ),
              const SizedBox(height: 10),
            ],
            PrimaryButton(
              label: l10n.taskDetailsTitle,
              icon: Icons.open_in_new,
              onPressed: _saving ? null : _openDetails,
            ),
          ],
        ),
      ),
    );
  }
}
