import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../data/issue_repository.dart';
import '../../location/location_service.dart';
import '../priority/priority_breakdown.dart';
import '../priority/priority_context.dart';
import '../task_problems/task_problem.dart';
import '../task_problems/task_problem_repository.dart';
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
    this.problems,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final IssueRepository issues;
  final LocationService location;

  /// The boosts this device knows (SF-3); the route is computed again when
  /// they arrive.
  final PriorityContext priority;

  /// Problems with tasks (SF-8); null: none are known.
  final TaskProblemRepository? problems;

  /// How many open tasks are left out because of a problem (FR-22).
  int get leftOut => _leftOut;
  int _leftOut = 0;

  /// The time used for the waiting days (tests pass a fixed one).
  final DateTime Function() _clock;

  /// The current route, null until both the issues and the start are known.
  RoutePlan? get plan => _plan;
  RoutePlan? _plan;

  /// True when the open issues could not be loaded.
  bool get loadFailed => _loadFailed;
  bool _loadFailed = false;

  /// True when the phone has no answer from the server: the route is the last
  /// loaded one (SF-26, NFR-16). Only after [offlineAfter], because at every
  /// start the copy on the phone comes first.
  bool get mayBeOld => _mayBeOld;
  bool _mayBeOld = false;

  /// An empty list from the phone, and no answer yet: nobody knows whether
  /// there are tasks.
  bool get waitingForServer => _fromPhone && !_mayBeOld;
  bool _fromPhone = false;
  Timer? _offlineTimer;

  static const Duration offlineAfter = Duration(seconds: 3);

  /// True while the device location is being read.
  bool get locating => _locating;
  bool _locating = false;

  /// The time of the last computation: the cards explain the same scores
  /// that ordered the route.
  DateTime? _computedAt;

  List<Issue>? _openIssues;
  RouteStart? _start;
  List<TaskProblem> _problems = const [];
  StreamSubscription<List<Issue>>? _subscription;
  StreamSubscription<List<TaskProblem>>? _problemsSubscription;
  StreamSubscription<bool>? _sourceSubscription;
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
    _sourceSubscription = issues.watchOpenIssuesFromPhone().listen(
      _onSource,
      // The list itself reports its errors above.
      onError: (Object e) => debugPrint('Source not known: $e'),
    );
    // The route works without them: then a task with a problem is in it too.
    _problemsSubscription = problems?.watchUndecided().listen((list) {
      _problems = list;
      _recompute();
    }, onError: (Object e) => debugPrint('Problems not loaded: $e'));
    _locate();
  }

  void _onSource(bool fromPhone) {
    if (fromPhone == _fromPhone) return;
    _fromPhone = fromPhone;
    _offlineTimer?.cancel();
    if (fromPhone) {
      _offlineTimer = Timer(offlineAfter, () {
        _mayBeOld = true;
        _notify();
      });
    } else {
      _mayBeOld = false;
    }
    _notify();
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
      final out = {
        for (final problem in _problems)
          if (problem.keepsOutOfRoute(now)) problem.issueId,
      };
      final doable = [
        for (final issue in open)
          if (!out.contains(issue.id)) issue,
      ];
      _leftOut = open.length - doable.length;
      _plan = planRoute(
        start,
        selectRouteIssues(doable, now, boosts: priority.value),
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
    _problemsSubscription?.cancel();
    _sourceSubscription?.cancel();
    _offlineTimer?.cancel();
    super.dispose();
  }
}
