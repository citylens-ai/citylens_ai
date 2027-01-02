import 'package:material_ui/material_ui.dart';

import '../../data/app_services.dart';
import '../../l10n/app_localizations.dart';
import '../drive_mode/drive_bar.dart';
import '../shift_start/shift_bar.dart';
import '../shift_start/shift_controller.dart';
import 'route_planner.dart';
import 'daily_route_controller.dart';
import '../../routes.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/language_menu_button.dart';
import '../../widgets/message_card.dart';
import '../../widgets/plain_header.dart';
import 'map_above_list.dart';
import 'route_map.dart';
import 'route_notices.dart';
import 'route_texts.dart';
import 'task_card.dart';

/// S-2: the crew's daily route (crew home, SF-4: FR-12, FR-13). The manager
/// can open it too.
///
/// The open issues come live from Firestore; the 15 stops and their order
/// are computed on the device ([DailyRouteController]). Nothing is saved.
class DailyRouteScreen extends StatefulWidget {
  const DailyRouteScreen({super.key, this.controller, this.shifts});

  /// The route that S-10 already computed (SF-26). Null: the screen makes its
  /// own one.
  final DailyRouteController? controller;

  /// Given during a shift: then the screen can end it. Null for a manager.
  final ShiftController? shifts;

  @override
  State<DailyRouteScreen> createState() => _DailyRouteScreenState();
}

class _DailyRouteScreenState extends State<DailyRouteScreen> {
  /// The own one; null when the route was given.
  DailyRouteController? _ownController;

  DailyRouteController get _controller => widget.controller ?? _ownController!;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The services need `context`, so the controller is created here, once.
    if (widget.controller != null || _ownController != null) return;
    final services = AppServices.of(context);
    _ownController = DailyRouteController(
      issues: services.issues,
      location: services.location,
      priority: services.priority,
      problems: services.problems,
    )..start();
  }

  @override
  void dispose() {
    _ownController?.dispose();
    super.dispose();
  }

  void _openTask(RouteStop stop) => Navigator.pushNamed(
    context,
    AppRoutes.taskDetails,
    // S-5 loads the issue by its id (SF-5).
    arguments: stop.issue.id,
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final controller = _controller;
    final shifts = widget.shifts;
    final hasDrive = AppServices.of(context).drive != null;

    return Scaffold(
      drawer: const AppDrawer(),
      // SafeArea keeps the last task above the phone's navigation bar.
      body: SafeArea(
        top: false, // the header already handles the status bar
        child: Column(
          children: [
            ListenableBuilder(
              listenable: controller,
              builder: (context, _) => PlainHeader(
                title: l10n.dailyRouteTitle,
                // Light / dark is in the side menu.
                leading: const DrawerButton(),
                actions: [
                  IconButton(
                    tooltip: l10n.refreshRoute,
                    icon: const Icon(Icons.refresh),
                    onPressed: controller.locating ? null : controller.refresh,
                  ),
                  const LanguageMenuButton(iconOnly: true),
                ],
              ),
            ),
            Expanded(
              child: ListenableBuilder(
                listenable: controller,
                builder: (context, _) {
                  final plan = controller.plan;
                  if (plan != null &&
                      !(plan.stops.isEmpty && controller.waitingForServer)) {
                    return _Route(
                      plan: plan,
                      controller: controller,
                      onOpen: _openTask,
                    );
                  }
                  return controller.loadFailed
                      ? _Message(
                          text: l10n.issuesLoadError,
                          icon: Icons.cloud_off,
                        )
                      : const Center(child: CircularProgressIndicator());
                },
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: shifts == null && !hasDrive
          ? null
          : SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (shifts != null)
                    ShiftBar(route: controller, shifts: shifts),
                  if (hasDrive) const DriveBar(),
                ],
              ),
            ),
    );
  }
}

/// The map, the summary and the numbered tasks, in the new layout.
class _Route extends StatelessWidget {
  const _Route({
    required this.plan,
    required this.controller,
    required this.onOpen,
  });

  final RoutePlan plan;
  final DailyRouteController controller;
  final void Function(RouteStop stop) onOpen;

  /// How much of the first task shows under the map: its number, type and
  /// score.
  static const double _firstTaskPart = 88;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final notices = routeNotices(l10n, controller);
    if (plan.stops.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        children: [
          ...notices,
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: noTasksCard(l10n, controller),
          ),
        ],
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        children: [
          MapAboveList(
            available: constraints.maxHeight - 4 - _firstTaskPart,
            map: RouteMap(plan: plan, onStopTap: onOpen),
            below: Column(
              children: [
                const SizedBox(height: 6),
                ...notices,
                _SummaryCard(plan: plan),
              ],
            ),
          ),
          for (final stop in plan.stops)
            TaskCard(
              key: ValueKey(stop.issue.id),
              number: stop.number,
              issue: stop.issue,
              priority: controller.priorityOf(stop.issue),
              onTap: () => onOpen(stop),
            ),
        ],
      ),
    );
  }
}

/// "6 tasks · 2.4 km · 1:35 hours" (FR-12).
class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.plan});

  final RoutePlan plan;

  @override
  Widget build(BuildContext context) {
    return IconRowCard(
      icon: Icons.route,
      text: AppLocalizations.of(context)
          .routeTotals(plan.stops.length, routeKm(plan), routeDuration(plan)),
      style: Theme.of(context).textTheme.titleMedium,
    );
  }
}

/// A message in a rounded card: the issues did not load.
class _Message extends StatelessWidget {
  const _Message({required this.text, required this.icon});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: MessageCard(icon: icon, title: text),
    ),
  );
}
