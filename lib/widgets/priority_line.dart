import 'package:material_ui/material_ui.dart';

import '../data/app_services.dart';
import '../l10n/app_localizations.dart';
import '../logic/priority_breakdown.dart';
import '../models/issue.dart';
import '../models/sensitive_place.dart';
import '../theme.dart';

/// The explanation line of a priority score (FR-41), in the app language.
String priorityExplanation(AppLocalizations l10n, PriorityBreakdown p) {
  String part(String text, int points) =>
      '$text ${l10n.priorityPoints(points)}';

  final parts = [
    part(l10n.prioritySeverity(p.severity), p.severityPoints),
    if (p.reporterPoints > 0)
      part(l10n.reportersCount(p.reportersCount), p.reporterPoints),
    if (p.waitingPoints > 0)
      part(l10n.priorityWaiting(p.waitingDays), p.waitingPoints),
    if (p.nearPlace case final place?)
      part(_nearPlaceText(l10n, place), p.placePoints),
    if (p.rainTomorrow) part(l10n.priorityRain, p.rainPoints),
  ];
  return [
    if (p.isUrgent) l10n.urgentBadge,
    '${l10n.priorityTotal(p.total)} ${parts.join(' · ')}',
  ].join(' · ');
}

String _nearPlaceText(
  AppLocalizations l10n,
  NearPlace place,
) => switch (place.type) {
  SensitivePlaceType.school => l10n.priorityNearSchool(place.meters),
  SensitivePlaceType.kindergarten => l10n.priorityNearKindergarten(
    place.meters,
  ),
  SensitivePlaceType.clinicOrHospital => l10n.priorityNearClinic(place.meters),
  SensitivePlaceType.placeOfWorship => l10n.priorityNearWorship(place.meters),
};

/// [priorityExplanation] as a wrapping line of text (safe at 130% text scale).
class PriorityLine extends StatelessWidget {
  const PriorityLine({super.key, required this.priority});

  final PriorityBreakdown priority;

  @override
  Widget build(BuildContext context) {
    return PriorityBreakdownText(
      text: priorityExplanation(AppLocalizations.of(context), priority),
      isUrgent: priority.isUrgent,
    );
  }
}

/// Pure presentation widget for a readable priority breakdown line.
/// Used by [PriorityLine] and the standalone UI Sandbox.
class PriorityBreakdownText extends StatelessWidget {
  const PriorityBreakdownText({
    super.key,
    required this.text,
    this.isUrgent = false,
  });

  final String text;
  final bool isUrgent;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final theme = Theme.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.insights,
          size: 18,
          color: isUrgent ? colors.urgentAccent : colors.mutedText,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.mutedText,
            ),
          ),
        ),
      ],
    );
  }
}

/// The [PriorityLine] of one issue with the boosts this device knows.
class IssuePriorityLine extends StatelessWidget {
  const IssuePriorityLine({super.key, required this.issue});

  final Issue issue;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<PriorityBoosts>(
      valueListenable: AppServices.of(context).priority,
      builder: (context, boosts, _) =>
          PriorityLine(priority: boosts.breakdown(issue, DateTime.now())),
    );
  }
}
