import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../data/issue_repository.dart';
import '../../location/location_service.dart';
import '../priority/priority_breakdown.dart';
import '../priority/priority_context.dart';
import 'route_planner.dart';
import '../../models/issue.dart';

/// The logic of S-2 Daily route (SF-4): the open issues (live) + the start
/// point -> the 15 stops in order with the totals. Nothing is written to
/// Firestore: the route is computed on the device each time (PRD 1.4).
///
/// The route is computed again on every change of the open issues (a task
/// closed, an issue marked urgent), from the same start point. [refresh]
/// also reads the device location again.
class DailyRouteController extends ChangeNotifier {
  DailyRouteController({
    required this.issues,
    required this.location,
    required this.priority,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final IssueRepository issues;
  final LocationService location;

  /// The boosts this device knows (SF-3); the route is computed again when
  /// they arrive.
  final PriorityContext priority;

  /// The time used for the waiting days (tests pass a fixed one).
  final DateTime Function() _clock;

  /// The current route, null until both the issues and the start are known.
  RoutePlan? get plan => _plan;
  RoutePlan? _plan;

  /// True when the open issues could not be loaded.
  bool get loadFailed => _loadFailed;
  bool _loadFailed = false;

  /// True while the device location is being read.
  bool get locating => _locating;
  bool _locating = false;

  /// The time of the last computation: the cards explain the same scores
  /// that ordered the route.
  DateTime? _computedAt;

  List<Issue>? _openIssues;
  RouteStart? _start;
  StreamSubscription<List<Issue>>? _subscription;
  bool _disposed = false;

  /// Starts listening. Call once.
  void start() {
    priority.addListener(_recompute);
    // In the background: the route does not wait for it (NFR-21).
    priority.ensureLoaded();
    _subscription = issues.watchOpenIssues().listen(
      (open) {
        _openIssues = open;
        _loadFailed = false;
        _recompute();
      },
      onError: (Object _) {
        _loadFailed = true;
        _notify();
      },
    );
    _locate();
  }

  /// Reads the device location again and recomputes the route.
  Future<void> refresh() => _locate();

  /// Why [issue] is in the route: its score parts (FR-41).
  PriorityBreakdown priorityOf(Issue issue) =>
      priority.value.breakdown(issue, _computedAt ?? _clock());

  Future<void> _locate() async {
    if (_locating) return;
    _locating = true;
    _notify();
    try {
      final found = await location.currentLocation();
      _start = routeStart(found.point);
    } catch (_) {
      // No permission, location off, no signal (LocationException), or any
      // other location error: the route must still work, so start from the
      // depot (US-4).
      _start = routeStart(null);
    }
    _locating = false;
    _recompute();
  }

  void _recompute() {
    final open = _openIssues;
    final start = _start;
    if (open != null && start != null) {
      final now = _clock();
      _computedAt = now;
      _plan = planRoute(
        start,
        selectRouteIssues(open, now, boosts: priority.value),
      );
    }
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    priority.removeListener(_recompute);
    _subscription?.cancel();
    super.dispose();
  }
}
