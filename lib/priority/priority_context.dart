import 'package:material_ui/material_ui.dart';

import '../logic/priority_breakdown.dart';
import '../models/sensitive_place.dart';
import 'places_source.dart';
import 'rain_source.dart';

/// The priority boosts this device knows (SF-3), for every screen that
/// shows or orders tasks. Starts with no boosts; [ensureLoaded] fills it in
/// the background and listeners (the S-2 route) recompute when it changes.
///
/// Only crew and manager screens call [ensureLoaded] (S-2, S-8), so a
/// resident's phone never contacts the services.
class PriorityContext extends ValueNotifier<PriorityBoosts> {
  /// Without sources it never loads anything (tests, and the default when
  /// the app is started without them).
  PriorityContext({this.places, this.rain}) : super(PriorityBoosts.none);

  /// The sensitive places (FR-39).
  final PlacesSource? places;

  /// The rain forecast (FR-40).
  final RainSource? rain;
  Future<void>? _loading;

  /// Loads what is missing or old. Never throws and never waits for the
  /// screen: a failure leaves the boost at 0 (NFR-21).
  Future<void> ensureLoaded() =>
      _loading ??= _load().whenComplete(() => _loading = null);

  Future<void> _load() async {
    // First what the device has (cache or bundled snapshot): no network,
    // so S-2 shows the place boost at once.
    final local = await _try(() async => places?.onDevice());
    if (local != null && local.isNotEmpty && value.places.isEmpty) {
      value = PriorityBoosts(places: local, rainTomorrow: value.rainTomorrow);
    }
    // Then refresh in the background. Both at once; each one alone can fail
    // without hurting the other.
    final (loaded, mm) = await (_loadPlaces(), _loadRain()).wait;
    final next = PriorityBoosts(
      places: loaded ?? value.places,
      rainTomorrow: mm != null && mm >= rainThresholdMm,
    );
    if (next.places != value.places ||
        next.rainTomorrow != value.rainTomorrow) {
      value = next;
    }
  }

  Future<List<SensitivePlace>?> _loadPlaces() =>
      _try(() async => places?.load()); // null: keep what we have (NFR-21)

  static Future<T?> _try<T>(Future<T?> Function() load) async {
    try {
      return await load();
    } catch (_) {
      return null;
    }
  }

  Future<double?> _loadRain() async {
    try {
      return await rain?.next24HoursMm();
    } catch (_) {
      return null; // No rain boost (NFR-21).
    }
  }
}
