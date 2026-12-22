// SF-3, FR-40: rain in the next 24 hours from Open-Meteo, cached for an
// hour; 2 mm or more boosts potholes by 5. No network: a fake HTTP client.
import 'dart:convert';

import 'package:citylens_ai/features/priority/priority_breakdown.dart';
import 'package:citylens_ai/models/issue.dart';
import 'package:citylens_ai/features/priority/sensitive_place.dart';
import 'package:citylens_ai/features/priority/places_source.dart';
import 'package:citylens_ai/features/priority/priority_context.dart';
import 'package:citylens_ai/features/priority/rain_source.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes/fake_places_source.dart';
import 'fakes/fake_rain_source.dart';

/// An Open-Meteo answer for 48 hours from 13.12.2026 00:00 GMT, where hour
/// i has [mmAt] (i).
String _forecast(double Function(int hour) mmAt) => jsonEncode({
  'hourly': {
    'time': [
      for (var i = 0; i < 48; i++)
        DateTime.utc(
          2026,
          12,
          13,
        ).add(Duration(hours: i)).toIso8601String().substring(0, 16),
    ],
    'precipitation': [for (var i = 0; i < 48; i++) mmAt(i)],
  },
});

Issue _issue(IssueType type) => Issue(
  id: type.code,
  type: type,
  severity: 3,
  status: IssueStatus.received,
  lat: 32.71,
  lng: 35.56,
  geohash: '',
  priorityScore: 0,
  reportersCount: 1,
  createdAt: DateTime(2026, 12, 13),
  descriptionHe: 'TEST',
  descriptionAr: 'TEST',
);

void main() {
  group('sumNext24Hours', () {
    test('from the current hour, for 24 hours', () {
      // 1 mm in every hour: 24 hours = 24 mm, whatever the minute is.
      expect(
        sumNext24Hours(_forecast((_) => 1), DateTime.utc(2026, 12, 13, 10, 30)),
        24,
      );
      // Rain only at 09:00 (before now) and 34:00 (after 24 hours).
      final edges = _forecast((i) => i == 9 || i == 34 ? 5 : 0);
      expect(sumNext24Hours(edges, DateTime.utc(2026, 12, 13, 10)), 0);
      // Rain at 10:00 (now) and 33:00 (the last hour): both count.
      final inside = _forecast((i) => i == 10 || i == 33 ? 1.5 : 0);
      expect(sumNext24Hours(inside, DateTime.utc(2026, 12, 13, 10, 59)), 3);
    });

    test('not an Open-Meteo answer: FormatException', () {
      expect(
        () => sumNext24Hours('{}', DateTime.utc(2026)),
        throwsFormatException,
      );
      expect(
        () => sumNext24Hours('not json', DateTime.utc(2026)),
        throwsFormatException,
      );
    });
  });

  group('OpenMeteoRainSource (cache for an hour)', () {
    late DateTime now;
    late List<http.Request> requests;
    late http.Response Function() reply;

    OpenMeteoRainSource source() => OpenMeteoRainSource(
      clock: () => now,
      client: MockClient((request) async {
        requests.add(request);
        return reply();
      }),
    );

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      now = DateTime.utc(2026, 12, 13, 10);
      requests = [];
      reply = () => http.Response(_forecast((_) => 0.25), 200);
    });

    test('asks for the village centre in GMT, with our User-Agent', () async {
      expect(await source().next24HoursMm(), 6);
      final uri = requests.single.url;
      expect(uri.host, 'api.open-meteo.com');
      expect(uri.queryParameters['hourly'], 'precipitation');
      expect(uri.queryParameters['timezone'], 'GMT');
      expect(uri.queryParameters['latitude'], '32.71');
      expect(requests.single.headers['User-Agent'], serviceUserAgent);
    });

    test('20 minutes later: the saved forecast, no request (US-17)', () async {
      await source().next24HoursMm();
      now = now.add(const Duration(minutes: 20));
      expect(await source().next24HoursMm(), 6);
      expect(requests, hasLength(1));

      now = now.add(const Duration(minutes: 41));
      await source().next24HoursMm();
      expect(requests, hasLength(2));
    });

    test('a failure is no rain, and the next try waits an hour', () async {
      reply = () => http.Response('down', 503);
      expect(await source().next24HoursMm(), isNull);
      expect(await source().next24HoursMm(), isNull);
      expect(requests, hasLength(1));
    });

    test('a bad answer or no network is no rain (NFR-21)', () async {
      reply = () => http.Response('<html>', 200);
      expect(await source().next24HoursMm(), isNull);

      SharedPreferences.setMockInitialValues({});
      reply = () => throw http.ClientException('offline');
      expect(await source().next24HoursMm(), isNull);
    });
  });

  group('the rain boost', () {
    test('potholes only: +5', () {
      const boosts = PriorityBoosts(rainTomorrow: true);
      final now = DateTime(2026, 12, 13, 10);
      expect(boosts.breakdown(_issue(IssueType.pothole), now).rainPoints, 5);
      for (final type in IssueType.values.where(
        (t) => t != IssueType.pothole,
      )) {
        expect(boosts.breakdown(_issue(type), now).rainPoints, 0);
      }
    });

    test('2 mm or more (US-17): 5 yes, 2 yes, 1.5 no, unknown no', () async {
      for (final (mm, rain) in [
        (5.0, true),
        (2.0, true),
        (1.5, false),
        (null, false),
      ]) {
        final context = PriorityContext(rain: FakeRainSource(mm: mm));
        await context.ensureLoaded();
        expect(context.value.rainTomorrow, rain, reason: '$mm mm');
      }
    });

    test('a failing forecast keeps the places (each one alone)', () async {
      const school = SensitivePlace(
        id: 'way/1',
        type: SensitivePlaceType.school,
        lat: 32.71,
        lng: 35.56,
      );
      final context = PriorityContext(
        places: FakePlacesSource(places: [school]),
        rain: FakeRainSource(error: StateError('down')),
      );
      await context.ensureLoaded();
      expect(context.value.places, [school]);
      expect(context.value.rainTomorrow, isFalse);
    });
  });
}
