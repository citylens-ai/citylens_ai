import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../../models/issue.dart';
import '../../theme.dart';
import '../../widgets/issue_type_icon.dart';
import '../../widgets/severity_label.dart';
import '../priority/priority_breakdown.dart';
import '../priority/priority_line.dart';
import 'stop_badge.dart';

/// One numbered stop in the daily route list (S-2). Layout by simadokhan:
/// the number in the color of the severity, a small pill with the priority
/// score, and a terracotta border around urgent tasks.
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

  /// When given, the score and the explanation line are shown (FR-41).
  final PriorityBreakdown? priority;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.appColors;

    return Card(
      // The ripple of a tap stays inside the round corners.
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: issue.isUrgent
            ? BorderSide(color: colors.urgentAccent, width: 2)
            : BorderSide(color: colors.cardBorder),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              StopBadge(
                number: number,
                severity: issue.severity,
                isUrgent: issue.isUrgent,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Wrap (not Row) so long text moves to the next line at
                    // 130% scale.
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Icon(issue.type.icon, color: theme.colorScheme.primary),
                        Text(
                          issue.type.label(l10n),
                          style: theme.textTheme.titleMedium,
                        ),
                        if (priority case final priority?)
                          _ScorePill(priority: priority),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        SeverityLabel(severity: issue.severity),
                        Text(
                          // place is optional (display only).
                          [
                            if (issue.place case final place?)
                              bidiIsolate(place),
                            l10n.reportersCount(issue.reportersCount),
                          ].join(' · '),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colors.mutedText,
                          ),
                        ),
                      ],
                    ),
                    if (priority case final priority?) ...[
                      const SizedBox(height: 8),
                      PriorityLine(priority: priority),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 4),
              SizedBox(
                height: StopBadge.size,
                child: Icon(Icons.chevron_right, color: colors.mutedText),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The priority score alone, to compare tasks at a glance. [PriorityLine]
/// below says the same number with its name, so a screen reader skips this.
class _ScorePill extends StatelessWidget {
  const _ScorePill({required this.priority});

  final PriorityBreakdown priority;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final isUrgent = priority.isUrgent;
    return ExcludeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        decoration: ShapeDecoration(
          color: isUrgent ? colors.urgentBadge : colors.calmTint,
          shape: StadiumBorder(
            side: BorderSide(
              color: isUrgent ? colors.urgentAccent : colors.calmAccent,
            ),
          ),
        ),
        child: Text(
          '${priority.total}',
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
            color: isUrgent ? colors.onUrgentBadge : colors.onCalmTint,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
