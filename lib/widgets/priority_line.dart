import 'package:material_ui/material_ui.dart';

import '../data/app_services.dart';
import '../l10n/app_localizations.dart';
import '../logic/priority_breakdown.dart';
import '../models/issue.dart';
import '../models/sensitive_place.dart';

/// The explanation line of a priority score (FR-41), in the app language:
/// "עדיפות 86: חומרה 5 (50) · 14 מדווחים (20) · ממתינה 3 ימים (3) ·
/// 40 מ' מבית ספר (8) · גשם מחר (5)".
/// Only the parts that add points are shown; urgent issues start with
/// "דחופה".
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

/// [priorityExplanation] as a line of text. It wraps at large text sizes
/// instead of being cut (NFR-11).
class PriorityLine extends StatelessWidget {
  const PriorityLine({super.key, required this.priority});

  final PriorityBreakdown priority;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.insights,
          size: 20,
          color: theme.colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            priorityExplanation(AppLocalizations.of(context), priority),
            style: theme.textTheme.bodyMedium,
          ),
        ),
      ],
    );
  }
}

/// The [PriorityLine] of one issue with the boosts this device knows. It
/// updates by itself when they finish loading (S-5, S-8).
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
