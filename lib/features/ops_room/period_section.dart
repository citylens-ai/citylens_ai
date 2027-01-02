import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../models/issue.dart';
import '../../theme.dart';
import '../../widgets/message_card.dart';
import '../task_problems/task_problem_card.dart' show problemDayText;
import 'metric_card.dart';
import 'period_metrics.dart';

/// "For a period" in the metrics tab (S-8, SF-27, FR-26): the choice of the
/// dates, always visible, and the results of these days.
class PeriodSection extends StatelessWidget {
  const PeriodSection({
    super.key,
    required this.issues,
    required this.choice,
    required this.period,
    required this.now,
    required this.onChanged,
  });

  final List<Issue> issues;
  final PeriodChoice choice;
  final MetricsPeriod period;
  final DateTime now;

  /// The dates are given only with [PeriodChoice.ownDates].
  final void Function(PeriodChoice choice, MetricsPeriod? dates) onChanged;

  /// Older than the first report of the project.
  static final DateTime _firstDate = DateTime(2026);

  /// The chosen day above the calendar is very large by default, and would be
  /// cut on a small phone with large text.
  static Widget _withWholeTitle(BuildContext context, Widget? picker) {
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        datePickerTheme: theme.datePickerTheme.copyWith(
          headerHeadlineStyle: theme.textTheme.titleMedium,
        ),
      ),
      child: picker!,
    );
  }

  /// The picker does not open on a day it does not offer, for example after
  /// the clock of the phone was set back.
  static DateTime _between(DateTime day, DateTime first, DateTime last) =>
      day.isBefore(first) ? first : (day.isAfter(last) ? last : day);

  /// The first day, then the last day. Two small pickers: the range picker of
  /// Flutter cuts its title on a small phone with large text.
  Future<void> _chooseDates(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final first = await showDatePicker(
      context: context,
      initialDate: _between(period.first, _firstDate, now),
      firstDate: _firstDate,
      lastDate: now,
      currentDate: now,
      helpText: l10n.periodFrom,
      builder: _withWholeTitle,
    );
    // Closed without a choice: everything stays as it was.
    if (first == null || !context.mounted) return;
    final last = await showDatePicker(
      context: context,
      initialDate: _between(period.last, first, now),
      firstDate: first,
      lastDate: now,
      currentDate: now,
      helpText: l10n.periodTo,
      builder: _withWholeTitle,
    );
    if (last == null || !context.mounted) return;
    onChanged(PeriodChoice.ownDates, MetricsPeriod(first, last));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.appColors;
    final metrics = PeriodMetrics.of(issues, period, now: now);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final option in PeriodChoice.values)
              ChoiceChip(
                label: Text(switch (option) {
                  PeriodChoice.last7Days => l10n.periodLast7Days,
                  PeriodChoice.last30Days => l10n.periodLast30Days,
                  PeriodChoice.thisMonth => l10n.periodThisMonth,
                  PeriodChoice.ownDates => l10n.periodOwnDates,
                }),
                checkmarkColor: colors.onCalmTint,
                selected: option == choice,
                // "Own dates" also opens when it is already chosen, to change
                // the dates.
                onSelected: (_) => option == PeriodChoice.ownDates
                    ? _chooseDates(context)
                    : onChanged(option, null),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Icon(Icons.date_range, color: colors.primaryInk),
            const SizedBox(width: 8),
            Expanded(
              child: Semantics(
                liveRegion: true,
                child: Text(
                  _datesText(l10n),
                  style: theme.textTheme.titleMedium,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (metrics.isEmpty)
          MessageCard(icon: Icons.event_busy, title: l10n.periodNoData)
        else
          _Numbers(metrics: metrics),
      ],
    );
  }

  String _datesText(AppLocalizations l10n) {
    final first = problemDayText(l10n, period.first);
    final last = problemDayText(l10n, period.last);
    return first == last ? first : l10n.periodDates(first, last);
  }
}

class _Numbers extends StatelessWidget {
  const _Numbers({required this.metrics});

  final PeriodMetrics metrics;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;
    final average = metrics.averageResponse;
    final time = average == null ? null : responseTimeOf(average);
    return Column(
      children: [
        MetricCardPair(
          MetricCard(
            value: '${metrics.opened}',
            label: l10n.periodOpened,
            icon: Icons.add_location_alt_outlined,
            colors: colors.statusReceived,
          ),
          MetricCard(
            value: '${metrics.fixed}',
            label: l10n.periodFixed,
            icon: Icons.task_alt,
            colors: colors.statusFixed,
          ),
        ),
        const SizedBox(height: 12),
        MetricCardPair(
          MetricCard(
            value: switch (time) {
              null => '-',
              // Less than 3 minutes: "0.0" would look like no result.
              (value: 0, inDays: _) => l10n.periodLessThan(
                NumberFormat('0.0', l10n.localeName).format(0.1),
              ),
              _ => NumberFormat('0.0', l10n.localeName).format(time.value),
            },
            label: switch (time?.inDays) {
              null => l10n.periodResponse,
              true => l10n.periodResponseDays,
              false => l10n.periodResponseHours,
            },
            note: switch (metrics) {
              PeriodMetrics(fixed: 0) => l10n.periodNothingFixed,
              PeriodMetrics(measured: 0) => l10n.periodNotMeasured,
              _ => l10n.periodMeasured(metrics.measured),
            },
            icon: Icons.timer_outlined,
            colors: colors.statusReceived,
          ),
          MetricCard(
            value: '${metrics.closedWithoutRepair}',
            label: l10n.periodNoRepair,
            note: l10n.periodNoRepairNote,
            icon: Icons.do_not_disturb_on_outlined,
            colors: colors.statusReceived,
          ),
        ),
      ],
    );
  }
}
