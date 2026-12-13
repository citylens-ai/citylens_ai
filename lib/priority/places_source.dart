import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../location/village.dart';
import '../models/sensitive_place.dart';

/// Where the sensitive places come from (FR-39). Returns null when there
/// are none to use (never loaded and the service failed): the boost is
/// then 0 (NFR-21).
abstract class PlacesSource {
  Future<List<SensitivePlace>?> load();
}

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
  return '[out:json][timeout:25];'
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

/// The places from Overpass API, cached on the device (shared_preferences).
/// In Sprint 01 they are not saved in Firestore (PRD 1.4).
///
/// Few requests (R-18): the cache is used for [maxAge]; after a failure the
/// next try waits [retryAfter]. A stale cache is better than nothing, so it
/// is still used when a refresh fails.
class OverpassPlacesSource implements PlacesSource {
  OverpassPlacesSource({
    http.Client? client,
    DateTime Function()? clock,
    this.endpoint = 'https://overpass-api.de/api/interpreter',
  }) : _client = client ?? http.Client(),
       _clock = clock ?? DateTime.now;

  static const Duration maxAge = Duration(days: 30);
  static const Duration retryAfter = Duration(hours: 1);
  static const Duration timeout = Duration(seconds: 30);

  static const _placesKey = 'sensitivePlaces.places';
  static const _fetchedAtKey = 'sensitivePlaces.fetchedAt';
  static const _triedAtKey = 'sensitivePlaces.triedAt';

  final http.Client _client;
  final DateTime Function() _clock;
  final String endpoint;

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
      return cached;
    }

    await prefs.setString(_triedAtKey, now.toIso8601String());
    try {
      final response = await _client
          .post(
            Uri.parse(endpoint),
            headers: {'User-Agent': serviceUserAgent},
            body: {'data': overpassQuery()},
          )
          .timeout(timeout);
      if (response.statusCode != 200) return cached;
      final places = parseOverpassPlaces(utf8.decode(response.bodyBytes));
      await prefs.setString(
        _placesKey,
        jsonEncode(places.map(_toJson).toList()),
      );
      await prefs.setString(_fetchedAtKey, now.toIso8601String());
      return places;
    } catch (_) {
      // Offline, timeout, server error or a bad answer: never block (NFR-21).
      return cached;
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
          SensitivePlace(
            id: item['id'] as String,
            type: SensitivePlaceType.values.byName(item['type'] as String),
            lat: (item['lat'] as num).toDouble(),
            lng: (item['lng'] as num).toDouble(),
            name: item['name'] as String?,
          ),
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
