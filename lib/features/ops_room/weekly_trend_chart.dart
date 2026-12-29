import 'dart:math';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../theme.dart';
import 'recent_days.dart';

/// Issues opened and fixed on each of the last 7 days (S-8, metrics, SF-17,
/// FR-69). The numbers are always written under the bars, and a day without
/// issues has no bar. The time runs in the direction of the language.
class WeeklyTrendChart extends StatelessWidget {
  const WeeklyTrendChart({super.key, required this.days});

  /// The oldest first, today last.
  final List<DayCount> days;

  static const double _barsHeight = 88;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.appColors;
    final highest = days.fold(
      1,
      (most, day) => max(most, max(day.opened, day.fixed)),
    );
    final openedColor = colors.urgentAccent;
    final fixedColor = colors.calmAccent;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.trendTitle, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            // The legend also gives the sums. Same order as the two rows of
            // numbers under the bars.
            Wrap(
              spacing: 16,
              runSpacing: 6,
              children: [
                _Legend(
                  color: openedColor,
                  text: l10n.trendOpened(
                    days.fold(0, (sum, day) => sum + day.opened),
                  ),
                ),
                _Legend(
                  color: fixedColor,
                  text: l10n.trendFixed(
                    days.fold(0, (sum, day) => sum + day.fixed),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final day in days)
                  Expanded(
                    child: Semantics(
                      container: true,
                      label: l10n.trendDay(
                        _dayName(l10n, day.day),
                        day.opened,
                        day.fixed,
                      ),
                      // The label says it all; without this, a screen reader
                      // would also read loose letters and numbers.
                      excludeSemantics: true,
                      child: Column(
                        children: [
                          SizedBox(
                            height: _barsHeight,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                _Bar(
                                  color: openedColor,
                                  height: _barsHeight * day.opened / highest,
                                ),
                                const SizedBox(width: 4),
                                _Bar(
                                  color: fixedColor,
                                  height: _barsHeight * day.fixed / highest,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 6),
                          _Cell(
                            text: DateFormat(
                              'EEEEE',
                              l10n.localeName,
                            ).format(day.day),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colors.mutedText,
                            ),
                          ),
                          _Cell(
                            text: '${day.opened}',
                            dot: openedColor,
                            style: theme.textTheme.titleMedium,
                          ),
                          _Cell(
                            text: '${day.fixed}',
                            dot: fixedColor,
                            style: theme.textTheme.titleMedium,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// "Tuesday, December 29", with 0-9 also in Arabic (like S-7).
  static String _dayName(AppLocalizations l10n, DateTime day) {
    final format = DateFormat.MMMMEEEEd(l10n.localeName)
      ..useNativeDigits = false;
    return format.format(day);
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.color, required this.height});

  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) => Container(
    key: const ValueKey('trend bar'),
    width: 8,
    height: height,
    decoration: ShapeDecoration(color: color, shape: const StadiumBorder()),
  );
}

/// A letter or a number under the bars. It gets smaller only when it does not
/// fit: 7 columns on a small phone with large text.
class _Cell extends StatelessWidget {
  const _Cell({required this.text, required this.style, this.dot});

  final String text;
  final TextStyle? style;
  final Color? dot;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (dot case final dot?) ...[
          _Dot(color: dot, size: 6),
          const SizedBox(width: 3),
        ],
        Text(text, style: style),
      ],
    ),
  );
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.text});

  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      _Dot(color: color, size: 10),
      const SizedBox(width: 6),
      Flexible(
        child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
      ),
    ],
  );
}

class _Dot extends StatelessWidget {
  const _Dot({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}
