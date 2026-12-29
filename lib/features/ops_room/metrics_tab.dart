import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import 'ops_metrics.dart';
import '../../models/issue.dart';
import '../../theme.dart';
import 'metric_card.dart';
import 'open_by_type_chart.dart';
import 'weekly_trend_chart.dart';

/// The "מדדים" tab of the ops room (S-8): real numbers computed on the
/// device from the same issues stream as the map (no extra reads).
class MetricsTab extends StatelessWidget {
  const MetricsTab({super.key, required this.issues});

  final List<Issue> issues;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;
    final metrics = OpsMetrics.of(issues, now: DateTime.now());
    final locale = Localizations.localeOf(context).toLanguageTag();
    final average = metrics.averageWaitingDays;

    final calm = colors.statusReceived;
    final urgent = StatusColors(
      background: colors.urgentBadge,
      foreground: colors.onUrgentBadge,
      accent: colors.urgentAccent,
    );

    // Two cards per row, both as tall as the taller one.
    Widget pair(Widget a, Widget b) => IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: a),
          const SizedBox(width: 12),
          Expanded(child: b),
        ],
      ),
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      children: [
        pair(
          MetricCard(
            value: '${metrics.openCount}',
            label: l10n.metricOpen,
            icon: Icons.folder_open,
            colors: calm,
          ),
          MetricCard(
            value: '${metrics.urgentOpenCount}',
            label: l10n.metricUrgent,
            icon: Icons.priority_high,
            colors: urgent,
          ),
        ),
        const SizedBox(height: 12),
        pair(
          MetricCard(
            value: '${metrics.fixedLast7Days}',
            label: l10n.metricFixed7Days,
            icon: Icons.task_alt,
            colors: colors.statusFixed,
          ),
          MetricCard(
            value: average == null
                ? '-'
                : NumberFormat('0.0', locale).format(average),
            label: l10n.metricAvgWaiting,
            icon: Icons.schedule,
            colors: calm,
          ),
        ),
        const SizedBox(height: 6),
        WeeklyTrendChart(days: metrics.days),
        OpenByTypeChart(counts: metrics.openByType),
      ],
    );
  }
}
