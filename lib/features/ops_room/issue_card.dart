import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../../models/issue.dart';
import '../../theme.dart';
import '../../widgets/issue_type_icon.dart';
import '../report/status_chip.dart';
import 'severity_badge.dart';
import 'urgent_badge.dart';

/// One issue in the list of the ops room (S-8): the severity in its color, the
/// type, who reported it and the status. Urgent issues have a terracotta
/// border, like the urgent tasks of S-2.
class IssueCard extends StatelessWidget {
  const IssueCard({
    super.key,
    required this.issue,
    required this.onTap,
    this.showUrgent = true,
  });

  final Issue issue;

  /// False on the village map (S-9): "urgent" is for the staff.
  final bool showUrgent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.appColors;
    final isUrgent = issue.isUrgent && showUrgent;

    return Card(
      // The ripple of a tap stays inside the round corners.
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: isUrgent
            ? BorderSide(color: colors.urgentAccent, width: 2)
            : BorderSide(color: colors.cardBorder),
      ),
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SeverityBadge(severity: issue.severity),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            issue.type.icon,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              issue.type.label(l10n),
                              style: theme.textTheme.titleMedium,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        reportersText(l10n, issue),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.mutedText,
                        ),
                      ),
                      const SizedBox(height: 8),
                      // Wrap: at 130% text the second badge gets its own line.
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          StatusChip(
                            status: issue.status,
                            noRepair: issue.noRepair,
                          ),
                          if (isUrgent) const UrgentBadge(),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                SizedBox(
                  height: SeverityBadge.size,
                  child: Icon(Icons.chevron_right, color: colors.mutedText),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "Main street · 3 reporters", or only the reporters when no place is known.
String reportersText(AppLocalizations l10n, Issue issue) => [
  if (issue.place case final place?) bidiIsolate(place),
  l10n.reportersCount(issue.reportersCount),
].join(' · ');
