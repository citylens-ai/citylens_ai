// SF-3, FR-39: the sensitive places bundled with the app, used until the
// first Overpass answer (a new phone, or a busy server).
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:citylens_ai/features/priority/priority_breakdown.dart';
import 'package:citylens_ai/features/priority/sensitive_place.dart';
import 'package:citylens_ai/features/priority/places_source.dart';
import 'package:citylens_ai/features/priority/priority_context.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes/fake_places_source.dart';

const _snapshot = '''
{"fetchedAt": "2026-12-13T09:12:06Z",
 "places": [{"id": "way/1", "type": "school", "lat": 32.7132, "lng": 35.5747}]}''';

const _school = SensitivePlace(
  id: 'way/1',
  type: SensitivePlaceType.school,
  lat: 32.7132,
  lng: 35.5747,
);

void main() {
  test('the real asset: listed in pubspec, parses, and has the school '
      'next to TEST 7', () {
    expect(
      File('pubspec.yaml').readAsStringSync(),
      contains(placesSnapshotAsset),
    );
    final text = File(placesSnapshotAsset).readAsStringSync();
    expect(DateTime.parse(jsonDecode(text)['fetchedAt'] as String), isNotNull);
    final places = parsePlacesSnapshot(text);
    expect(places, isNotEmpty);
    expect(places.map((p) => p.id), contains('way/163271427'));
    // TEST 7 (seeded 13.12.2026) is about 34 m from that school.
    final near = nearPlaceOf(32.71350, 35.57480, places);
    expect(near?.type, SensitivePlaceType.school);
    expect(near?.meters, inInclusiveRange(30, 40));
  });

  group('OverpassPlacesSource.onDevice (no network)', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    OverpassPlacesSource source({Future<String> Function()? snapshot}) =>
        OverpassPlacesSource(
          client: MockClient((_) async => throw StateError('no network here')),
          readSnapshot: snapshot ?? () async => _snapshot,
        );

    test('no cache: the bundled snapshot', () async {
      final places = await source().onDevice();
      expect(places?.single.id, 'way/1');
    });

    test('a device cache wins over the snapshot', () async {
      SharedPreferences.setMockInitialValues({
        'sensitivePlaces.places': jsonEncode([
          {'id': 'node/9', 'type': 'kindergarten', 'lat': 32.7, 'lng': 35.5},
        ]),
      });
      final places = await source().onDevice();
      expect(places?.single.id, 'node/9');
    });

    test('a missing or broken snapshot: null, no crash', () async {
      expect(await source(snapshot: () async => '<html>').onDevice(), isNull);
      expect(
        await source(
          snapshot: () async => throw StateError('no asset'),
        ).onDevice(),
        isNull,
      );
    });
  });

  group('PriorityContext with a snapshot', () {
    test('the snapshot shows before the network answers, then the fresh '
        'places replace it', () async {
      final fresh = SensitivePlace(
        id: 'way/2',
        type: SensitivePlaceType.kindergarten,
        lat: 32.70,
        lng: 35.55,
      );
      final source = FakePlacesSource(
        onDevicePlaces: [_school],
        places: [_school, fresh],
      )..hold = Completer<void>();
      final context = PriorityContext(places: source);
      final loading = context.ensureLoaded();
      await pumpEventQueue();
      expect(context.value.places, [_school]); // at once, no network

      source.hold!.complete();
      await loading;
      expect(context.value.places, [_school, fresh]);
    });

    test('Overpass fails: the snapshot stays (NFR-21)', () async {
      final context = PriorityContext(
        places: FakePlacesSource(
          onDevicePlaces: [_school],
          error: http.ClientException('busy'),
        ),
      );
      await context.ensureLoaded();
      expect(context.value.places, [_school]);
    });
  });
}
