import 'dart:async';

import 'package:citylens_ai/features/priority/sensitive_place.dart';
import 'package:citylens_ai/features/priority/places_source.dart';

/// [PlacesSource] for tests: [load] returns [places] (null: none), after
/// [hold] when set, or throws [error]. [onDevice] returns [onDevicePlaces].
class FakePlacesSource implements PlacesSource {
  FakePlacesSource({this.places = const [], this.error, this.onDevicePlaces});

  List<SensitivePlace>? places;

  /// What the device has before any network call (cache or snapshot).
  List<SensitivePlace>? onDevicePlaces;

  @override
  Future<List<SensitivePlace>?> onDevice() async => onDevicePlaces;

  Object? error;
  Completer<void>? hold;
  int calls = 0;

  @override
  Future<List<SensitivePlace>?> load() async {
    calls++;
    await hold?.future;
    final error = this.error;
    if (error != null) throw error;
    return places;
  }
}
