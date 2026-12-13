import 'package:material_ui/material_ui.dart';

import '../data/app_services.dart';
import '../l10n/app_localizations.dart';
import '../logic/route_planner.dart';
import '../route/daily_route_controller.dart';
import '../routes.dart';
import '../theme.dart';
import '../widgets/app_drawer.dart';
import '../widgets/gradient_app_bar.dart';
import '../widgets/language_menu_button.dart';
import '../widgets/route_map.dart';
import '../widgets/task_card.dart';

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
      appBar: GradientAppBar(
        title: Text(l10n.dailyRouteTitle),
        actions: [
          ListenableBuilder(
            listenable: controller,
            builder: (context, _) => IconButton(
              tooltip: l10n.refreshRoute,
              icon: const Icon(Icons.refresh),
              onPressed: controller.locating ? null : controller.refresh,
            ),
          ),
          const LanguageMenuButton(),
        ],
      ),
      drawer: const AppDrawer(),
      body: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final plan = controller.plan;
          if (plan == null) {
            return controller.loadFailed
                ? _Message(text: l10n.issuesLoadError, icon: Icons.cloud_off)
                : const Center(child: CircularProgressIndicator());
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (controller.loadFailed)
                _Notice(text: l10n.issuesLoadError, icon: Icons.cloud_off),
              if (plan.start.fromDepot)
                _Notice(
                  text: l10n.routeFromDepot,
                  icon: Icons.warehouse_outlined,
                ),
              if (plan.stops.isEmpty)
                _Message(text: l10n.noOpenTasks, icon: Icons.task_alt)
              else ...[
                RouteMap(plan: plan, onStopTap: _openTask),
                const SizedBox(height: 12),
                _SummaryCard(plan: plan),
                const SizedBox(height: 4),
                for (final stop in plan.stops)
                  TaskCard(
                    key: ValueKey(stop.issue.id),
                    number: stop.number,
                    issue: stop.issue,
                    priority: controller.priorityOf(stop.issue),
                    onTap: () => _openTask(stop),
                  ),
              ],
            ],
          );
        },
      ),
      // Fixed at the bottom of the screen, outside the scrolling list.
      // Drive mode (S-3) is still the prototype (Sprint 2).
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ElevatedButton.icon(
            onPressed: () => Navigator.pushNamed(context, AppRoutes.driveMode),
            icon: const Icon(Icons.directions_car),
            label: Text(l10n.startDrive),
          ),
        ),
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
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final appColors = context.appColors;

    return Card(
      color: appColors.tealTint,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: theme.colorScheme.primary,
          foregroundColor: theme.colorScheme.onPrimary,
          child: const Icon(Icons.route),
        ),
        title: Text(
          l10n.routeTotals(
            plan.stops.length,
            plan.totalKm.toStringAsFixed(1),
            _duration(plan.totalMinutes),
          ),
          style: theme.textTheme.titleMedium?.copyWith(
            color: appColors.onTealTint,
          ),
        ),
      ),
    );
  }
}

/// A one-line notice above the route (start from the depot, stale data).
class _Notice extends StatelessWidget {
  const _Notice({required this.text, required this.icon});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: theme.colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(child: Text(text, style: theme.textTheme.bodyLarge)),
          ],
        ),
      ),
    );
  }
}

/// A centred message: no open tasks, or the issues did not load.
class _Message extends StatelessWidget {
  const _Message({required this.text, required this.icon});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 56, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(height: 12),
          Text(
            text,
            style: theme.textTheme.bodyLarge,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
