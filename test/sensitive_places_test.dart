// SF-3, FR-39: sensitive places from Overpass API, cached on the device,
// and the 50 m boost. No network: the HTTP client is a fake.
import 'dart:convert';

import 'package:citylens_ai/features/priority/priority_breakdown.dart';
import 'package:citylens_ai/features/daily_route/route_planner.dart';
import 'package:citylens_ai/models/issue.dart';
import 'package:citylens_ai/features/priority/sensitive_place.dart';
import 'package:citylens_ai/features/priority/places_source.dart';
import 'package:citylens_ai/features/priority/priority_context.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes/fake_places_source.dart';

/// Metres -> degrees of latitude (the Haversine earth radius).
double _degrees(double meters) => meters / 111194.9266;

const _school = SensitivePlace(
  id: 'way/1',
  type: SensitivePlaceType.school,
  lat: 32.7132,
  lng: 35.5747,
);

Issue _issue(String id, double lat, {int severity = 3}) => Issue(
  id: id,
  type: IssueType.pothole,
  severity: severity,
  status: IssueStatus.received,
  lat: lat,
  lng: 35.5747,
  geohash: '',
  priorityScore: 0,
  reportersCount: 1,
  createdAt: DateTime(2026, 12, 13),
  descriptionHe: 'TEST',
  descriptionAr: 'TEST',
);

const _answer = '''
{"elements": [
  {"type": "node", "id": 1, "lat": 32.71, "lon": 35.56,
   "tags": {"amenity": "kindergarten", "name": "Gan"}},
  {"type": "way", "id": 2, "center": {"lat": 32.72, "lon": 35.57},
   "tags": {"amenity": "school"}},
  {"type": "way", "id": 3, "center": {"lat": 32.73, "lon": 35.58},
   "tags": {"healthcare": "hospital"}},
  {"type": "node", "id": 4, "lat": 32.70, "lon": 35.55,
   "tags": {"amenity": "place_of_worship"}},
  {"type": "node", "id": 5, "lat": 32.70, "lon": 35.55,
   "tags": {"amenity": "cafe"}},
  {"type": "way", "id": 6, "tags": {"amenity": "school"}}
]}''';

void main() {
  group('placeTypeOf: exactly the four PRD types', () {
    test('OpenStreetMap tags', () {
      expect(placeTypeOf({'amenity': 'school'}), SensitivePlaceType.school);
      expect(
        placeTypeOf({'amenity': 'kindergarten'}),
        SensitivePlaceType.kindergarten,
      );
      for (final tags in [
        {'amenity': 'clinic'},
        {'amenity': 'doctors'},
        {'amenity': 'hospital'},
        {'healthcare': 'clinic'},
        {'healthcare': 'hospital'},
      ]) {
        expect(placeTypeOf(tags), SensitivePlaceType.clinicOrHospital);
      }
      expect(
        placeTypeOf({'amenity': 'place_of_worship'}),
        SensitivePlaceType.placeOfWorship,
      );
      expect(placeTypeOf({'amenity': 'cafe'}), isNull);
      expect(placeTypeOf({'healthcare': 'pharmacy'}), isNull);
    });
  });

  group('parseOverpassPlaces', () {
    test('nodes, and buildings by their centre; unknown or no position '
        'skipped', () {
      final places = parseOverpassPlaces(_answer);
      expect(places.map((p) => p.id), ['node/1', 'way/2', 'way/3', 'node/4']);
      expect(places.first.name, 'Gan');
      expect(places[1].lat, 32.72);
      expect(places[2].type, SensitivePlaceType.clinicOrHospital);
    });

    test('not an Overpass answer: FormatException', () {
      expect(() => parseOverpassPlaces('{}'), throwsFormatException);
      expect(() => parseOverpassPlaces('<html>'), throwsFormatException);
    });

    test('one query for the village box, with every tag', () {
      final query = overpassQuery();
      expect(query, contains('(32.68,35.524,32.74,35.596)'));
      expect(query, contains('place_of_worship'));
      expect(query, contains('out center tags'));
    });
  });

  group('OverpassPlacesSource (cache on the device)', () {
    late DateTime now;
    late List<http.Request> requests;
    late http.Response Function() reply;

    OverpassPlacesSource source() => OverpassPlacesSource(
      clock: () => now,
      client: MockClient((request) async {
        requests.add(request);
        return reply();
      }),
    );

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      now = DateTime(2026, 12, 13, 10);
      requests = [];
      reply = () => http.Response.bytes(utf8.encode(_answer), 200);
    });

    test('loads once, with our User-Agent, then uses the cache for a '
        'month', () async {
      expect(await source().load(), hasLength(4));
      expect(requests, hasLength(1));
      expect(requests.single.headers['User-Agent'], serviceUserAgent);
      expect(requests.single.bodyFields['data'], overpassQuery());

      now = now.add(const Duration(days: 29));
      expect(await source().load(), hasLength(4));
      expect(requests, hasLength(1)); // no new request (US-16)

      now = now.add(const Duration(days: 2));
      await source().load();
      expect(requests, hasLength(2)); // older than 30 days: refreshed
    });

    test('every server fails, no cache: null; the next try waits 15 '
        'minutes', () async {
      reply = () => http.Response('busy', 429);
      expect(await source().load(), isNull);
      expect(requests, hasLength(overpassEndpoints.length));
      expect(await source().load(), isNull);
      expect(requests, hasLength(overpassEndpoints.length)); // waiting

      now = now.add(const Duration(minutes: 15));
      reply = () => http.Response.bytes(utf8.encode(_answer), 200);
      expect(await source().load(), hasLength(4));
      expect(requests, hasLength(overpassEndpoints.length + 1));
    });

    // The bug found on the emulator (13.12.2026): overpass-api.de took about
    // 38 s to answer (busy), the app gave up after 30 s, and the other
    // servers answer "200" with an HTML error page. The places never loaded.
    test('a slow main server: the next server is used', () async {
      final asked = <String>[];
      final places = await OverpassPlacesSource(
        clock: () => now,
        timeout: const Duration(milliseconds: 50),
        client: MockClient((request) async {
          asked.add(request.url.host);
          if (request.url.host == 'overpass-api.de') {
            await Future<void>.delayed(const Duration(milliseconds: 300));
          }
          return http.Response.bytes(utf8.encode(_answer), 200);
        }),
      ).load();
      expect(places, hasLength(4));
      expect(asked, ['overpass-api.de', 'overpass.kumi.systems']);
    });

    test('"200" with an HTML error page is a failure: next server', () async {
      final asked = <String>[];
      final places = await OverpassPlacesSource(
        clock: () => now,
        client: MockClient((request) async {
          asked.add(request.url.host);
          return switch (request.url.host) {
            'overpass-api.de' => http.Response('# 502 at capacity', 502),
            'overpass.kumi.systems' => http.Response(
              '<?xml version="1.0"?><html>runtime error</html>',
              200,
            ),
            _ => http.Response.bytes(utf8.encode(_answer), 200),
          };
        }),
      ).load();
      expect(places, hasLength(4));
      expect(asked, hasLength(3));
    });

    test('the query lets a busy server wait up to 60 s', () {
      expect(overpassQuery(), startsWith('[out:json][timeout:60];'));
      expect(
        OverpassPlacesSource().timeout,
        greaterThan(const Duration(seconds: 60)),
      );
    });

    test('a failed refresh keeps the old places', () async {
      await source().load();
      now = now.add(const Duration(days: 31));
      reply = () => throw http.ClientException('offline');
      expect(await source().load(), hasLength(4));
    });

    test('a bad answer is a failure (NFR-21)', () async {
      reply = () => http.Response('<html>error</html>', 200);
      expect(await source().load(), isNull);
    });
  });

  group('nearPlaceOf and the boost', () {
    test('50 m counts, 51 m does not (US-16)', () {
      final at50 = nearPlaceOf(_school.lat + _degrees(49.99), 35.5747, [
        _school,
      ]);
      expect(at50?.meters, 50);
      expect(at50?.type, SensitivePlaceType.school);
      expect(
        nearPlaceOf(_school.lat + _degrees(51), 35.5747, [_school]),
        isNull,
      );
      expect(nearPlaceOf(_school.lat, 35.5747, const []), isNull);
    });

    test('the closest place is the one shown', () {
      final kindergarten = SensitivePlace(
        id: 'node/2',
        type: SensitivePlaceType.kindergarten,
        lat: _school.lat + _degrees(10),
        lng: 35.5747,
      );
      final near = nearPlaceOf(_school.lat + _degrees(15), 35.5747, [
        _school,
        kindergarten,
      ]);
      expect(near?.type, SensitivePlaceType.kindergarten);
      expect(near?.meters, 5);
    });

    test('40 m from a school: 8 points more than 200 m away (US-16)', () {
      final now = DateTime(2026, 12, 13, 10);
      const boosts = PriorityBoosts(places: [_school]);
      final near = boosts.breakdown(
        _issue('near', _school.lat + _degrees(40)),
        now,
      );
      final far = boosts.breakdown(
        _issue('far', _school.lat + _degrees(200)),
        now,
      );
      expect(near.total - far.total, 8);
    });

    test('the boost can bring an issue into the 15 stops', () {
      final now = DateTime(2026, 12, 13, 10);
      // 16 issues with the same score: the id breaks the tie, so "near" is
      // the 16th. Next to a school it gets 8 more points.
      final issues = [
        for (var i = 0; i < 15; i++)
          _issue('far$i', _school.lat + _degrees(500 + i.toDouble())),
        _issue('near', _school.lat + _degrees(20)),
      ];
      expect(
        selectRouteIssues(issues, now).map((i) => i.id),
        isNot(contains('near')),
      );
      expect(
        selectRouteIssues(
          issues,
          now,
          boosts: const PriorityBoosts(places: [_school]),
        ).first.id,
        'near',
      );
    });
  });

  group('PriorityContext', () {
    test('loads in the background and tells its listeners', () async {
      final context = PriorityContext(
        places: FakePlacesSource(places: [_school]),
      );
      var changes = 0;
      context.addListener(() => changes++);
      expect(context.value.places, isEmpty);

      await context.ensureLoaded();
      expect(context.value.places, [_school]);
      expect(changes, 1);
    });

    test('a failing or empty source leaves no boosts (NFR-21)', () async {
      final failing = PriorityContext(
        places: FakePlacesSource(error: StateError('down')),
      );
      await failing.ensureLoaded();
      expect(failing.value.places, isEmpty);

      final none = PriorityContext(places: FakePlacesSource(places: null));
      await none.ensureLoaded();
      expect(none.value.places, isEmpty);
    });

    test('two calls at once load once', () async {
      final source = FakePlacesSource(places: [_school]);
      final context = PriorityContext(places: source);
      await Future.wait([context.ensureLoaded(), context.ensureLoaded()]);
      expect(source.calls, 1);
    });
  });
}
