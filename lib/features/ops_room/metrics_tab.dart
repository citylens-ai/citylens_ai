import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import 'ops_metrics.dart';
import '../../models/issue.dart';
import '../../theme.dart';
import 'metric_card.dart';
import 'open_by_type_chart.dart';
import 'period_metrics.dart';
import 'period_section.dart';
import 'weekly_trend_chart.dart';

/// The "מדדים" tab of the ops room (S-8): real numbers computed on the
/// device from the same issues stream as the map (no extra reads). First how
/// it is now, then the results of a period (SF-27).
class MetricsTab extends StatefulWidget {
  const MetricsTab({
    super.key,
    required this.issues,
    this.clock = DateTime.now,
  });

  final List<Issue> issues;
  final DateTime Function() clock;

  @override
  State<MetricsTab> createState() => _MetricsTabState();
}

// AutomaticKeepAlive: the chosen period stays when the manager looks at another
// tab. TabBarView would otherwise throw this state away.
class _MetricsTabState extends State<MetricsTab>
    with AutomaticKeepAliveClientMixin {
  PeriodChoice _choice = PeriodChoice.last30Days;

  /// Only for [PeriodChoice.ownDates]. The other periods follow the calendar.
  MetricsPeriod? _ownDates;
  late final AppLifecycleListener _lifecycle;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    // The phone may have slept over midnight: "today" is another day then.
    _lifecycle = AppLifecycleListener(onResume: () => setState(() {}));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // needed by AutomaticKeepAliveClientMixin
    final l10n = AppLocalizations.of(context);
    final now = widget.clock();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      children: [
        _SectionTitle(l10n.metricsNowTitle),
        _NowCards(metrics: OpsMetrics.of(widget.issues, now: now)),
        const SizedBox(height: 12),
        _SectionTitle(l10n.metricsPeriodTitle),
        PeriodSection(
          issues: widget.issues,
          choice: _choice,
          period: _ownDates ?? MetricsPeriod.of(_choice, now),
          now: now,
          onChanged: (choice, dates) => setState(() {
            _choice = choice;
            _ownDates = dates;
          }),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 4, 4, 10),
    child: Semantics(
      header: true,
      child: Text(text, style: Theme.of(context).textTheme.titleLarge),
    ),
  );
}

/// The open issues as they are now, and the last 7 days.
class _NowCards extends StatelessWidget {
  const _NowCards({required this.metrics});

  final OpsMetrics metrics;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;
    final average = metrics.averageWaitingDays;
    final calm = colors.statusReceived;
    final urgent = StatusColors(
      background: colors.urgentBadge,
      foreground: colors.onUrgentBadge,
      accent: colors.urgentAccent,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MetricCardPair(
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
        MetricCardPair(
          MetricCard(
            value: '${metrics.fixedLast7Days}',
            label: l10n.metricFixed7Days,
            icon: Icons.task_alt,
            colors: colors.statusFixed,
          ),
          MetricCard(
            value: average == null
                ? '-'
                : NumberFormat('0.0', l10n.localeName).format(average),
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
