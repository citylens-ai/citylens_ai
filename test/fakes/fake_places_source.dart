import 'dart:async';

import 'package:citylens_ai/models/sensitive_place.dart';
import 'package:citylens_ai/priority/places_source.dart';

/// [PlacesSource] for tests: returns [places] (null: none), after [hold]
/// when set, or throws [error].
class FakePlacesSource implements PlacesSource {
  FakePlacesSource({this.places = const [], this.error});

  List<SensitivePlace>? places;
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
