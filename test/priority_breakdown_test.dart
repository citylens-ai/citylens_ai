// SF-3: the parts of the priority score (FR-13) and the explanation line
// (FR-41). PRD section 11, "חישוב ציון העדיפות".
import 'package:citylens_ai/l10n/app_localizations.dart';
import 'package:citylens_ai/features/priority/priority_breakdown.dart';
import 'package:citylens_ai/features/daily_route/route_planner.dart';
import 'package:citylens_ai/models/issue.dart';
import 'package:citylens_ai/features/priority/sensitive_place.dart';
import 'package:citylens_ai/features/priority/priority_line.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

final _now = DateTime(2026, 12, 13, 10);

Issue _issue({
  int severity = 5,
  int reporters = 14,
  int waitingDays = 3,
  bool urgent = false,
}) => Issue(
  id: 'x',
  type: IssueType.pothole,
  severity: severity,
  status: IssueStatus.received,
  lat: 32.71,
  lng: 35.56,
  geohash: '',
  priorityScore: 0,
  reportersCount: reporters,
  createdAt: _now.subtract(Duration(days: waitingDays, hours: 1)),
  descriptionHe: 'TEST',
  descriptionAr: 'TEST',
  isUrgent: urgent,
  // Stored boosts are ignored in Sprint 01: computed on the device.
  nearSensitivePlace: true,
  rainTomorrow: true,
);

AppLocalizations _l10n(String code) => lookupAppLocalizations(Locale(code));

void main() {
  group('priorityBreakdown', () {
    test('the PRD example: severity 5, 14 reporters, 3 days = 73', () {
      final p = priorityBreakdown(_issue(), _now);
      expect(p.severityPoints, 50);
      expect(p.reporterPoints, 20); // capped at 10 reporters
      expect(p.waitingPoints, 3);
      expect(p.placePoints, 0); // the stored flag is not used
      expect(p.rainPoints, 0);
      expect(p.total, 73);
    });

    test('near a school and rain tomorrow: 73 + 8 + 5 = 86', () {
      final p = priorityBreakdown(
        _issue(),
        _now,
        nearPlace: const NearPlace(SensitivePlaceType.school, 40),
        rainTomorrow: true,
      );
      expect(p.placePoints, 8);
      expect(p.rainPoints, 5);
      expect(p.total, 86);
    });

    test('waiting days count up to 14 only; the real days are kept', () {
      final p = priorityBreakdown(_issue(waitingDays: 20), _now);
      expect(p.waitingDays, 20);
      expect(p.waitingPoints, 14);
    });

    test('the route uses the same score', () {
      expect(routeScore(_issue(), _now), 73);
    });
  });

  group('priorityExplanation', () {
    test('Hebrew: the full line of the PRD example (US-18)', () {
      final p = priorityBreakdown(
        _issue(),
        _now,
        nearPlace: const NearPlace(SensitivePlaceType.school, 40),
        rainTomorrow: true,
      );
      expect(
        priorityExplanation(_l10n('he'), p),
        'עדיפות 86: חומרה 5 (50) · 14 מדווחים (20) · ממתינה 3 ימים (3)'
        " · 40 מ' מבית ספר (8) · גשם מחר (5)",
      );
    });

    test('English: only the parts that add points (no waiting today)', () {
      final p = priorityBreakdown(
        _issue(severity: 3, reporters: 1, waitingDays: 0),
        _now,
      );
      expect(
        priorityExplanation(_l10n('en'), p),
        'Priority 32: Severity 3 (30) · 1 reporter (2)',
      );
    });

    test('an urgent issue starts with "Urgent"', () {
      final p = priorityBreakdown(_issue(urgent: true), _now);
      expect(priorityExplanation(_l10n('en'), p), startsWith('Urgent · '));
      expect(priorityExplanation(_l10n('he'), p), startsWith('דחופה · '));
    });

    test('every place type has its own text, in all three languages', () {
      for (final code in ['he', 'ar', 'en']) {
        final l10n = _l10n(code);
        final texts = {
          for (final type in SensitivePlaceType.values)
            priorityExplanation(
              l10n,
              priorityBreakdown(_issue(), _now, nearPlace: NearPlace(type, 7)),
            ),
        };
        expect(texts, hasLength(SensitivePlaceType.values.length));
      }
    });

    test('Arabic: built from the Arabic strings', () {
      final ar = _l10n('ar');
      final p = priorityBreakdown(
        _issue(),
        _now,
        nearPlace: const NearPlace(SensitivePlaceType.kindergarten, 12),
        rainTomorrow: true,
      );
      final line = priorityExplanation(ar, p);
      expect(line, startsWith(ar.priorityTotal(86)));
      expect(line, contains(ar.priorityNearKindergarten(12)));
      expect(line, contains(ar.priorityRain));
      expect(line, isNot(contains('עדיפות')));
    });
  });
}
