import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../location/village.dart';
import '../models/sensitive_place.dart';

/// Where the sensitive places come from (FR-39). Null means there are none
/// to use: the boost is then 0 (NFR-21).
abstract class PlacesSource {
  /// What the device already has, without the network: fast, so S-2 can
  /// show the boost at once.
  Future<List<SensitivePlace>?> onDevice();

  /// Fresh places when the device copy is missing or old (may use the
  /// network); else the device copy.
  Future<List<SensitivePlace>?> load();
}

/// The snapshot bundled with the app (a JSON asset): the same Overpass
/// query, run when the app was built. Used until the first Overpass answer,
/// so a new phone or a busy server still gets the boost (R-18).
const String placesSnapshotAsset = 'assets/data/sensitive_places.json';

/// Reads [placesSnapshotAsset]: `{"fetchedAt": ..., "places": [...]}`.
List<SensitivePlace> parsePlacesSnapshot(String text) {
  final json = jsonDecode(text) as Map<String, dynamic>;
  return [
    for (final item in json['places'] as List) _placeFromJson(item as Map),
  ];
}

SensitivePlace _placeFromJson(Map<dynamic, dynamic> item) => SensitivePlace(
  id: item['id'] as String,
  type: SensitivePlaceType.values.byName(item['type'] as String),
  lat: (item['lat'] as num).toDouble(),
  lng: (item['lng'] as num).toDouble(),
  name: item['name'] as String?,
);

/// Identifies the app to the free services, as their usage policies ask.
/// No personal details.
const String serviceUserAgent = 'CityLensAI/1.0 (student project)';

/// The OpenStreetMap tags of each PRD type (SensitivePlace entity):
/// school, kindergarten, clinic or hospital, place of worship.
SensitivePlaceType? placeTypeOf(Map<String, dynamic> tags) {
  final amenity = tags['amenity'];
  final healthcare = tags['healthcare'];
  return switch (amenity) {
    'school' => SensitivePlaceType.school,
    'kindergarten' => SensitivePlaceType.kindergarten,
    'clinic' || 'doctors' || 'hospital' => SensitivePlaceType.clinicOrHospital,
    'place_of_worship' => SensitivePlaceType.placeOfWorship,
    _ when healthcare == 'clinic' || healthcare == 'hospital' =>
      SensitivePlaceType.clinicOrHospital,
    _ => null,
  };
}

/// One Overpass query for the whole [villageBounds]. Buildings and areas
/// come with their centre point (`out center`).
String overpassQuery() {
  final b = villageBounds;
  final box = '(${b.south},${b.west},${b.north},${b.east})';
  // The server may wait for a free slot when it is busy: allow it 60 s.
  return '[out:json][timeout:60];'
      '('
      'nwr["amenity"~"^(school|kindergarten|clinic|doctors|hospital|place_of_worship)\$"]$box;'
      'nwr["healthcare"~"^(clinic|hospital)\$"]$box;'
      ');'
      'out center tags;';
}

/// Reads an Overpass JSON answer. Throws [FormatException] when it is not
/// one; skips elements without a known type or a position.
List<SensitivePlace> parseOverpassPlaces(String body) {
  final json = jsonDecode(body);
  if (json is! Map<String, dynamic> || json['elements'] is! List) {
    throw const FormatException('Not an Overpass answer');
  }
  final places = <SensitivePlace>[];
  for (final element in json['elements'] as List) {
    if (element is! Map<String, dynamic>) continue;
    final tags = element['tags'];
    if (tags is! Map<String, dynamic>) continue;
    final type = placeTypeOf(tags);
    final point = element['center'] is Map<String, dynamic>
        ? element['center'] as Map<String, dynamic>
        : element;
    final lat = point['lat'];
    final lng = point['lon'];
    if (type == null || lat is! num || lng is! num) continue;
    places.add(
      SensitivePlace(
        id: '${element['type']}/${element['id']}',
        type: type,
        lat: lat.toDouble(),
        lng: lng.toDouble(),
        name: tags['name'] as String?,
      ),
    );
  }
  return places;
}

/// Public Overpass servers, tried in this order until one answers with
/// valid data. The main one is often busy and can take 40 s to answer.
const List<String> overpassEndpoints = [
  'https://overpass-api.de/api/interpreter',
  'https://overpass.kumi.systems/api/interpreter',
  'https://overpass.private.coffee/api/interpreter',
];

/// Prints a debug-build log line about a free service (never shown to
/// users, NFR-21; nothing is printed in release builds).
void logService(String message) {
  if (kDebugMode) debugPrint('[SF-3] $message');
}

/// The places from Overpass API, cached on the device (shared_preferences).
/// In Sprint 01 they are not saved in Firestore (PRD 1.4).
///
/// Few requests (R-18): the cache is used for [maxAge]; after a failure the
/// next try waits [retryAfter]. A stale cache is better than nothing, so it
/// is still used when a refresh fails. Runs in the background: the route
/// never waits for it.
class OverpassPlacesSource implements PlacesSource {
  OverpassPlacesSource({
    http.Client? client,
    DateTime Function()? clock,
    this.endpoints = overpassEndpoints,
    this.timeout = const Duration(seconds: 90),
    Future<String> Function()? readSnapshot,
  }) : _client = client ?? http.Client(),
       _clock = clock ?? DateTime.now,
       _readSnapshot =
           readSnapshot ?? (() => rootBundle.loadString(placesSnapshotAsset));

  static const Duration maxAge = Duration(days: 30);
  static const Duration retryAfter = Duration(minutes: 15);

  /// The servers to try, in order.
  final List<String> endpoints;

  /// How long to wait for one server (longer than the query's 60 s).
  final Duration timeout;

  static const _placesKey = 'sensitivePlaces.places';
  static const _fetchedAtKey = 'sensitivePlaces.fetchedAt';
  static const _triedAtKey = 'sensitivePlaces.triedAt';

  final http.Client _client;
  final DateTime Function() _clock;
  final Future<String> Function() _readSnapshot;

  @override
  Future<List<SensitivePlace>?> onDevice() async {
    final cached = _readCache(await SharedPreferences.getInstance());
    if (cached != null) return cached;
    try {
      final snapshot = parsePlacesSnapshot(await _readSnapshot());
      logService('places: ${snapshot.length} from the bundled snapshot');
      return snapshot;
    } catch (error) {
      logService('places: no bundled snapshot: $error');
      return null;
    }
  }

  @override
  Future<List<SensitivePlace>?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final now = _clock();
    final cached = _readCache(prefs);
    final fetchedAt = _time(prefs, _fetchedAtKey);
    if (cached != null &&
        fetchedAt != null &&
        now.difference(fetchedAt) < maxAge) {
      return cached;
    }
    final triedAt = _time(prefs, _triedAtKey);
    if (triedAt != null && now.difference(triedAt) < retryAfter) {
      logService('places: last try failed at $triedAt, waiting');
      return cached;
    }

    await prefs.setString(_triedAtKey, now.toIso8601String());
    for (final endpoint in endpoints) {
      final places = await _fetch(endpoint);
      if (places == null) continue;
      await prefs.setString(
        _placesKey,
        jsonEncode(places.map(_toJson).toList()),
      );
      await prefs.setString(_fetchedAtKey, now.toIso8601String());
      logService('places: ${places.length} cached');
      return places;
    }
    logService('places: every server failed; boost 0 until the next try');
    return cached;
  }

  /// One server. Null when it fails: offline, timeout, an HTTP error, or a
  /// "200" that is not Overpass JSON (busy servers send HTML pages).
  Future<List<SensitivePlace>?> _fetch(String endpoint) async {
    final started = DateTime.now();
    try {
      final response = await _client
          .post(
            Uri.parse(endpoint),
            headers: {'User-Agent': serviceUserAgent},
            body: {'data': overpassQuery()},
          )
          .timeout(timeout);
      final ms = DateTime.now().difference(started).inMilliseconds;
      logService(
        'places: $endpoint -> HTTP ${response.statusCode}, '
        '${response.bodyBytes.length} bytes, $ms ms',
      );
      if (response.statusCode != 200) return null;
      return parseOverpassPlaces(utf8.decode(response.bodyBytes));
    } catch (error) {
      // Never block the route (NFR-21); the log helps us in debug builds.
      logService('places: $endpoint failed: $error');
      return null;
    }
  }

  static DateTime? _time(SharedPreferences prefs, String key) =>
      DateTime.tryParse(prefs.getString(key) ?? '');

  static List<SensitivePlace>? _readCache(SharedPreferences prefs) {
    final text = prefs.getString(_placesKey);
    if (text == null) return null;
    try {
      return [
        for (final item in jsonDecode(text) as List)
          _placeFromJson(item as Map),
      ];
    } catch (_) {
      return null; // A broken cache is ignored and loaded again.
    }
  }

  static Map<String, Object?> _toJson(SensitivePlace place) => {
    'id': place.id,
    'type': place.type.name,
    'lat': place.lat,
    'lng': place.lng,
    'name': place.name,
  };
}
