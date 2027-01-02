import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../theme.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/language_menu_button.dart';
import '../../widgets/message_card.dart';
import '../../widgets/plain_header.dart';
import '../daily_route/daily_route_controller.dart';
import '../daily_route/route_notices.dart';
import '../daily_route/route_planner.dart';
import '../daily_route/route_texts.dart';
import 'materials_list.dart';
import 'shift_controller.dart';

/// S-10: shift opening (SF-26, FR-44, US-20). How much work there is today and
/// what to take, before leaving.
class ShiftStartScreen extends StatelessWidget {
  const ShiftStartScreen({
    super.key,
    required this.route,
    required this.shifts,
  });

  /// The same route that S-2 shows.
  final DailyRouteController route;
  final ShiftController shifts;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      drawer: const AppDrawer(),
      body: SafeArea(
        top: false, // the header already handles the status bar
        child: Column(
          children: [
            ListenableBuilder(
              listenable: route,
              builder: (context, _) => PlainHeader(
                title: l10n.shiftStartTitle,
                leading: const DrawerButton(),
                actions: [
                  IconButton(
                    tooltip: l10n.refreshRoute,
                    icon: const Icon(Icons.refresh),
                    onPressed: route.locating ? null : route.refresh,
                  ),
                  const LanguageMenuButton(iconOnly: true),
                ],
              ),
            ),
            Expanded(
              child: ListenableBuilder(
                listenable: route,
                builder: (context, _) => _Summary(route: route, shifts: shifts),
              ),
            ),
          ],
        ),
      ),
      // Always possible: also without tasks, and when nothing was loaded.
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: PrimaryButton(
            label: l10n.startShift,
            icon: Icons.play_arrow,
            onPressed: shifts.start,
          ),
        ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.route, required this.shifts});

  final DailyRouteController route;
  final ShiftController shifts;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final plan = route.plan;
    final isKnown =
        route.loadFailed ||
        (plan != null && !(plan.stops.isEmpty && route.waitingForServer));
    if (!isKnown) {
      return const Center(child: CircularProgressIndicator());
    }
    final stops = plan?.stops ?? const <RouteStop>[];
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      children: [
        if (plan == null)
          MessageCard(icon: Icons.cloud_off, title: l10n.issuesLoadError)
        else ...[
          ...routeNotices(l10n, route),
          if (stops.isEmpty)
            noTasksCard(l10n, route)
          else ...[
            _NumbersCard(plan: plan),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: MaterialsList(
                  tasks: [for (final stop in stops) stop.issue.type],
                  shifts: shifts,
                ),
              ),
            ),
          ],
        ],
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
          child: Text(
            l10n.shiftOnlyOnPhone,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: context.appColors.mutedText),
          ),
        ),
      ],
    );
  }
}

/// Tasks, urgent tasks, distance and time: the totals of S-2, larger.
class _NumbersCard extends StatelessWidget {
  const _NumbersCard({required this.plan});

  final RoutePlan plan;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final urgent = plan.stops.where((stop) => stop.issue.isUrgent).length;
    Widget row(Widget a, Widget b) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: a),
        const SizedBox(width: 12),
        Expanded(child: b),
      ],
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            row(
              _Number(
                icon: Icons.checklist,
                value: '${plan.stops.length}',
                label: l10n.shiftTasks,
              ),
              _Number(
                icon: Icons.priority_high,
                value: '$urgent',
                label: l10n.shiftUrgent,
                isUrgent: urgent > 0,
              ),
            ),
            const SizedBox(height: 16),
            row(
              _Number(
                icon: Icons.route,
                value: routeKm(plan),
                label: l10n.shiftKm,
              ),
              _Number(
                icon: Icons.schedule,
                value: routeDuration(plan),
                label: l10n.shiftHours,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Number extends StatelessWidget {
  const _Number({
    required this.icon,
    required this.value,
    required this.label,
    this.isUrgent = false,
  });

  final IconData icon;
  final String value;
  final String label;
  final bool isUrgent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.appColors;
    // Read as one: "6, tasks".
    return MergeSemantics(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: isUrgent ? colors.urgentBadge : colors.calmTint,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              size: 24,
              color: isUrgent ? colors.onUrgentBadge : colors.onCalmTint,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colors.primaryInk,
                  ),
                ),
                Text(label, style: theme.textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
