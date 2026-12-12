import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../../logic/ops_metrics.dart';
import '../../models/issue.dart';
import '../../theme.dart';
import '../../widgets/issue_type_icon.dart';
import '../../widgets/metric_card.dart';

/// The "מדדים" tab of the ops room (S-8): real numbers computed on the
/// device from the same issues stream as the map (no extra reads).
class MetricsTab extends StatelessWidget {
  const MetricsTab({super.key, required this.issues});

  final List<Issue> issues;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.appColors;
    final metrics = OpsMetrics.of(issues, now: DateTime.now());
    final locale = Localizations.localeOf(context).toLanguageTag();
    final average = metrics.averageWaitingDays;

    // Two cards per row; each card keeps half the width.
    Widget pair(Widget a, Widget b) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: a),
        const SizedBox(width: 8),
        Expanded(child: b),
      ],
    );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        pair(
          MetricCard(
            value: '${metrics.openCount}',
            label: l10n.metricOpen,
            icon: Icons.error_outline,
            accentColor: colors.statusPlanned.accent,
          ),
          MetricCard(
            value: '${metrics.urgentOpenCount}',
            label: l10n.metricUrgent,
            icon: Icons.priority_high,
            accentColor: colors.amber,
          ),
        ),
        const SizedBox(height: 8),
        pair(
          MetricCard(
            value: '${metrics.fixedLast7Days}',
            label: l10n.metricFixed7Days,
            icon: Icons.task_alt,
            accentColor: colors.success,
          ),
          MetricCard(
            value: average == null
                ? '-'
                : NumberFormat('0.0', locale).format(average),
            label: l10n.metricAvgWaiting,
            icon: Icons.timer_outlined,
            accentColor: theme.colorScheme.primary,
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: Text(
                    l10n.openByTypeTitle,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                for (final type in IssueType.values)
                  ListTile(
                    leading: Icon(type.icon),
                    title: Text(type.label(l10n)),
                    trailing: Text(
                      '${metrics.openByType[type]}',
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
