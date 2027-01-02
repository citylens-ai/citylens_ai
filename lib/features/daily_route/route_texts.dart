import 'route_planner.dart';

/// The totals of a route as S-2 and S-10 show them, so both show the same.
String routeKm(RoutePlan plan) => plan.totalKm.toStringAsFixed(1);

/// Minutes as h:mm, like the wireframes.
String routeDuration(RoutePlan plan) =>
    '${plan.totalMinutes ~/ 60}:'
    '${(plan.totalMinutes % 60).toString().padLeft(2, '0')}';
