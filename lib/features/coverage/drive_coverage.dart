import 'dart:async';
import 'dart:math' show min;

import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import '../report/geohash.dart';
import 'coverage_repository.dart';

/// The areas that one drive passed (SF-15, FR-37).
///
/// They are saved together, when the drive ends or the app leaves the screen,
/// and not one by one: then all of them have the same time, and nobody can
/// read from the times which way the vehicle went.
class DriveCoverage {
  DriveCoverage(this._repository, {this.clock = DateTime.now});

  final CoverageRepository _repository;
  final DateTime Function() clock;

  /// Without a connection it is tried again, but not long after the last area
  /// was passed: the saved time is the time of the saving.
  static const Duration retryEvery = Duration(minutes: 1);
  static const Duration giveUpAfter = Duration(minutes: 30);

  /// One write may hold 500 documents.
  static const int cellsPerWrite = 400;

  /// Cells of this drive, so that each is saved at most once.
  final Set<String> _known = {};

  /// Passed but not saved yet.
  final Set<String> _waiting = {};
  DateTime? _lastPassed;
  Timer? _retry;
  bool _saving = false;
  bool _refused = false;

  void passed(List<LatLng> places) {
    if (_refused || places.isEmpty) return;
    _lastPassed = clock();
    for (final place in places) {
      final cell = encodeGeohash(
        place.latitude,
        place.longitude,
        precision: mergeCellPrecision,
      );
      if (_known.add(cell)) _waiting.add(cell);
    }
  }

  /// Saves what waits. It never throws: the drive does not depend on it.
  Future<void> save() async {
    if (_saving || _waiting.isEmpty) return;
    _retry?.cancel();
    _saving = true;
    try {
      while (_waiting.isNotEmpty) {
        final part = _waiting.take(min(cellsPerWrite, _waiting.length)).toSet();
        await _repository.saveScanned(part);
        _waiting.removeAll(part);
      }
    } on CoverageRefused {
      debugPrint('The scanned areas were refused.');
      _refused = true;
      _waiting.clear();
    } catch (e) {
      debugPrint('The scanned areas were not saved: $e');
      if (clock().difference(_lastPassed!) < giveUpAfter) {
        _retry = Timer(retryEvery, save);
      } else {
        _waiting.clear();
      }
    } finally {
      _saving = false;
    }
  }
}
