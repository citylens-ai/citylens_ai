import 'package:material_ui/material_ui.dart';

import '../logic/priority_breakdown.dart';
import 'places_source.dart';

/// The priority boosts this device knows (SF-3), for every screen that
/// shows or orders tasks. Starts with no boosts; [ensureLoaded] fills it in
/// the background and listeners (the S-2 route) recompute when it changes.
///
/// Only crew and manager screens call [ensureLoaded] (S-2, S-8), so a
/// resident's phone never contacts the services.
class PriorityContext extends ValueNotifier<PriorityBoosts> {
  /// Without sources it never loads anything (tests, and the default when
  /// the app is started without them).
  PriorityContext({this.places}) : super(PriorityBoosts.none);

  /// The sensitive places (FR-39).
  final PlacesSource? places;
  Future<void>? _loading;

  /// Loads what is missing or old. Never throws and never waits for the
  /// screen: a failure leaves the boost at 0 (NFR-21).
  Future<void> ensureLoaded() =>
      _loading ??= _load().whenComplete(() => _loading = null);

  Future<void> _load() async {
    final source = places;
    if (source == null) return;
    try {
      final places = await source.load();
      if (places != null) value = PriorityBoosts(places: places);
    } catch (_) {
      // Keep what we have (NFR-21).
    }
  }
}
