import 'package:material_ui/material_ui.dart';

import '../../data/app_services.dart';
import '../daily_route/daily_route_controller.dart';
import '../daily_route/daily_route_screen.dart';
import 'shift_controller.dart';
import 'shift_start_screen.dart';

/// The home of a worker at "/" (SF-26, FR-44): S-10 before the shift, S-2
/// during it. Opening and ending a shift only changes what is shown here, so
/// there is never a second screen to go back to.
///
/// Both screens get the same [DailyRouteController], so their numbers are the
/// same, and the open issues are read once.
class CrewHome extends StatefulWidget {
  const CrewHome({super.key});

  @override
  State<CrewHome> createState() => _CrewHomeState();
}

class _CrewHomeState extends State<CrewHome> {
  DailyRouteController? _route;
  ShiftController? _shifts;
  AppLifecycleListener? _lifecycle;
  bool _wasActive = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_route != null) return;
    final services = AppServices.of(context);
    final shifts = services.shifts;
    if (shifts == null) return; // S-2 makes its own controller
    _route = DailyRouteController(
      issues: services.issues,
      location: services.location,
      priority: services.priority,
      problems: services.problems,
    )..start();
    _wasActive = shifts.active != null;
    _shifts = shifts..addListener(_onShiftChanged);
    _lifecycle = AppLifecycleListener(onResume: shifts.check);
  }

  /// After a shift, S-10 shows the route from where the worker is now.
  void _onShiftChanged() {
    final isActive = _shifts!.active != null;
    if (_wasActive && !isActive) _route!.refresh();
    _wasActive = isActive;
  }

  @override
  void dispose() {
    _lifecycle?.dispose();
    _shifts?.removeListener(_onShiftChanged);
    _route?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shifts = _shifts;
    if (shifts == null) return const DailyRouteScreen();
    return ListenableBuilder(
      listenable: shifts,
      builder: (context, _) {
        if (shifts.isLoading) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return shifts.active == null
            ? ShiftStartScreen(route: _route!, shifts: shifts)
            : DailyRouteScreen(controller: _route, shifts: shifts);
      },
    );
  }
}
