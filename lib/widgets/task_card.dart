import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../l10n/labels.dart';
import '../logic/priority_breakdown.dart';
import '../models/issue.dart';
import '../theme.dart';
import 'issue_type_icon.dart';
import 'priority_line.dart';
import 'severity_label.dart';

/// Clean, soft-edged numbered task card for crew & manager (S-2 / S-8).
/// Shows issue type, severity, location/reporters, and priority breakdown.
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

  /// When given, the priority score and breakdown line are shown (FR-41).
  final PriorityBreakdown? priority;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.appColors;

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: theme.colorScheme.primary,
                foregroundColor: theme.colorScheme.onPrimary,
                child: Text(
                  '$number',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Icon(
                          issue.type.icon,
                          size: 20,
                          color: theme.colorScheme.primary,
                        ),
                        Text(
                          issue.type.label(l10n),
                          style: theme.textTheme.titleMedium,
                        ),
                        if (priority case final p?)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 2,
                            ),
                            decoration: ShapeDecoration(
                              color: p.isUrgent
                                  ? colors.urgentBadge
                                  : colors.calmTint,
                              shape: StadiumBorder(
                                side: BorderSide(
                                  color: p.isUrgent
                                      ? colors.urgentAccent
                                      : colors.calmAccent,
                                ),
                              ),
                            ),
                            child: Text(
                              '${p.total}',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: p.isUrgent
                                    ? colors.onUrgentBadge
                                    : colors.onCalmTint,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        SeverityLabel(severity: issue.severity),
                        Text(
                          [
                            if (issue.place case final place?)
                              bidiIsolate(place),
                            l10n.reportersCount(issue.reportersCount),
                          ].join(' · '),
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                    if (priority case final p?) ...[
                      const SizedBox(height: 8),
                      PriorityLine(priority: p),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 4),
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Icon(
                  Icons.chevron_right,
                  color: colors.mutedText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
