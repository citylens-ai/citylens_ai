import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../location/village.dart';
import 'places_source.dart' show logService, serviceUserAgent;

/// From this much rain in the next 24 hours, potholes get the boost
/// (FR-40, PRD: 2 mm or more).
const double rainThresholdMm = 2;

/// Where the forecast comes from (FR-40). Returns the millimetres of rain
/// expected in the next 24 hours, or null when unknown (the boost is then
/// 0, NFR-21).
abstract class RainSource {
  Future<double?> next24HoursMm();
}

/// Sums the hourly precipitation of an Open-Meteo answer from [now] (UTC)
/// for 24 hours. Throws [FormatException] when it is not one.
double sumNext24Hours(String body, DateTime now) {
  final json = jsonDecode(body);
  final hourly = json is Map<String, dynamic> ? json['hourly'] : null;
  final times = hourly is Map<String, dynamic> ? hourly['time'] : null;
  final amounts = hourly is Map<String, dynamic>
      ? hourly['precipitation']
      : null;
  if (times is! List || amounts is! List || times.length != amounts.length) {
    throw const FormatException('Not an Open-Meteo answer');
  }
  // The hour that contains now, and the 23 after it.
  final from = DateTime.utc(now.year, now.month, now.day, now.hour);
  final until = from.add(const Duration(hours: 24));
  var sum = 0.0;
  for (var i = 0; i < times.length; i++) {
    // We ask for GMT, so the times are UTC without a "Z".
    final time = DateTime.parse('${times[i]}Z');
    final amount = amounts[i];
    if (!time.isBefore(from) && time.isBefore(until) && amount is num) {
      sum += amount;
    }
  }
  return sum;
}

/// The forecast from Open-Meteo (free, no key; CC BY 4.0, credited in the
/// app menu and the README), cached on the device for an hour (FR-40).
/// After a failure the next try also waits an hour (R-18).
class OpenMeteoRainSource implements RainSource {
  OpenMeteoRainSource({http.Client? client, DateTime Function()? clock})
    : _client = client ?? http.Client(),
      _clock = clock ?? DateTime.now;

  static const Duration maxAge = Duration(hours: 1);
  static const Duration timeout = Duration(seconds: 10);

  static const _mmKey = 'rain.next24HoursMm';
  static const _fetchedAtKey = 'rain.fetchedAt';
  static const _triedAtKey = 'rain.triedAt';

  final http.Client _client;
  final DateTime Function() _clock;

  /// One point: the village centre (the village is small).
  static Uri forecastUri() => Uri.https('api.open-meteo.com', '/v1/forecast', {
    'latitude': '${villageCenter.latitude}',
    'longitude': '${villageCenter.longitude}',
    'hourly': 'precipitation',
    'forecast_days': '2',
    'timezone': 'GMT',
  });

  @override
  Future<double?> next24HoursMm() async {
    final prefs = await SharedPreferences.getInstance();
    final now = _clock();
    final fetchedAt = DateTime.tryParse(prefs.getString(_fetchedAtKey) ?? '');
    if (fetchedAt != null && now.difference(fetchedAt) < maxAge) {
      return prefs.getDouble(_mmKey);
    }
    final triedAt = DateTime.tryParse(prefs.getString(_triedAtKey) ?? '');
    if (triedAt != null && now.difference(triedAt) < maxAge) return null;

    await prefs.setString(_triedAtKey, now.toIso8601String());
    try {
      final response = await _client
          .get(forecastUri(), headers: {'User-Agent': serviceUserAgent})
          .timeout(timeout);
      logService('rain: HTTP ${response.statusCode}');
      if (response.statusCode != 200) return null;
      final mm = sumNext24Hours(response.body, now.toUtc());
      logService('rain: $mm mm in the next 24 hours');
      await prefs.setDouble(_mmKey, mm);
      await prefs.setString(_fetchedAtKey, now.toIso8601String());
      return mm;
    } catch (error) {
      // Every failure counts as no rain (FR-40, NFR-21).
      logService('rain: failed: $error');
      return null;
    }
  }
}
