import 'package:material_ui/material_ui.dart';

import '../../data/app_services.dart';
import '../../l10n/app_localizations.dart';
import 'route_planner.dart';
import 'daily_route_controller.dart';
import '../../routes.dart';
import '../../theme.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/language_menu_button.dart';
import '../../widgets/plain_header.dart';
import 'map_above_list.dart';
import 'route_map.dart';
import 'task_card.dart';

/// S-2: the crew's daily route (crew home, SF-4: FR-12, FR-13). The manager
/// can open it too.
///
/// The open issues come live from Firestore; the 15 stops and their order
/// are computed on the device ([DailyRouteController]). Nothing is saved.
class DailyRouteScreen extends StatefulWidget {
  const DailyRouteScreen({super.key});

  @override
  State<DailyRouteScreen> createState() => _DailyRouteScreenState();
}

class _DailyRouteScreenState extends State<DailyRouteScreen> {
  DailyRouteController? _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The services need `context`, so the controller is created here, once.
    if (_controller != null) return;
    final services = AppServices.of(context);
    _controller = DailyRouteController(
      issues: services.issues,
      location: services.location,
      priority: services.priority,
    )..start();
  }

  @override
  void dispose() {
    _controller?.dispose();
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
    final controller = _controller!;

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
                  if (plan != null) {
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
      // Sprint 2: the "Start drive" button (l10n.startDrive) goes here, when
      // drive mode (S-3) works on real data. See route_access.dart.
    );
  }
}

/// The map, the summary and the numbered tasks. Layout by simadokhan.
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
    final notices = [
      if (controller.loadFailed)
        _Notice(text: l10n.issuesLoadError, icon: Icons.cloud_off),
      if (plan.start.fromDepot)
        _Notice(text: l10n.routeFromDepot, icon: Icons.warehouse_outlined),
    ];
    if (plan.stops.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        children: [
          ...notices,
          _Message(text: l10n.noOpenTasks, icon: Icons.task_alt),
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

  /// Minutes as h:mm, like the wireframes.
  static String _duration(int minutes) =>
      '${minutes ~/ 60}:${(minutes % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    return _IconRowCard(
      icon: Icons.route,
      text: AppLocalizations.of(context).routeTotals(
        plan.stops.length,
        plan.totalKm.toStringAsFixed(1),
        _duration(plan.totalMinutes),
      ),
      style: Theme.of(context).textTheme.titleMedium,
    );
  }
}

/// A notice under the map (start from the depot, stale data).
class _Notice extends StatelessWidget {
  const _Notice({required this.text, required this.icon});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return _IconRowCard(
      icon: icon,
      text: text,
      style: theme.textTheme.bodyMedium,
      highlighted: true,
    );
  }
}

/// A rounded card with an icon and one text. [highlighted] cards have the
/// calm color as background, so a notice does not look like the summary.
class _IconRowCard extends StatelessWidget {
  const _IconRowCard({
    required this.icon,
    required this.text,
    required this.style,
    this.highlighted = false,
  });

  final IconData icon;
  final String text;
  final TextStyle? style;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Card(
      color: highlighted ? colors.calmTint : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            Container(
              width: highlighted ? 24 : 40,
              height: highlighted ? 24 : 40,
              decoration: BoxDecoration(
                color: colors.calmTint,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 24, color: colors.onCalmTint),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                text,
                style: style?.copyWith(
                  color: highlighted ? colors.onCalmTint : colors.primaryInk,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A message in a rounded card: no open tasks, or the issues did not load.
class _Message extends StatelessWidget {
  const _Message({required this.text, required this.icon});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: 32,
                  backgroundColor: colors.calmTint,
                  foregroundColor: colors.onCalmTint,
                  child: Icon(icon, size: 32),
                ),
                const SizedBox(height: 16),
                Text(
                  text,
                  style: Theme.of(context).textTheme.bodyLarge,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
