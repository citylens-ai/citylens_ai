import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../priority/priority_breakdown.dart';
import '../../models/issue.dart';
import '../../widgets/issue_type_icon.dart';
import '../priority/priority_line.dart';
import '../../widgets/severity_label.dart';

/// One numbered stop in the daily route list (S-2).
/// The number badge is neutral brand teal: only the severity pill carries
/// the severity color.
class TaskCard extends StatelessWidget {
  const TaskCard({
    super.key,
    required this.number,
    required this.issue,
    required this.onTap,
    this.priority,
  });

  final int number;
  final Issue issue;
  final VoidCallback onTap;

  /// When given, the explanation line is shown under the card (FR-41).
  final PriorityBreakdown? priority;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Card(
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: theme.colorScheme.primary,
          foregroundColor: theme.colorScheme.onPrimary,
          child: Text(
            '$number',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        // Wrap (not Row) so long text moves to the next line at 130% scale.
        title: Wrap(
          spacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Icon(issue.type.icon, color: theme.colorScheme.primary),
            Text(issue.type.label(l10n), style: theme.textTheme.titleMedium),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SeverityLabel(severity: issue.severity),
                  Text(
                    // place is optional (display only).
                    [
                      if (issue.place case final place?) bidiIsolate(place),
                      l10n.reportersCount(issue.reportersCount),
                    ].join(' · '),
                  ),
                ],
              ),
              if (priority case final priority?) ...[
                const SizedBox(height: 6),
                PriorityLine(priority: priority),
              ],
            ],
          ),
        ),
        trailing: Icon(
          Icons.chevron_right,
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
