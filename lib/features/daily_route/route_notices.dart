import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../theme.dart';
import '../../widgets/message_card.dart';
import 'daily_route_controller.dart';

/// What the worker must know about the route, on S-2 and on S-10: it may be
/// old, it starts at the depot, or tasks were left out.
List<Widget> routeNotices(AppLocalizations l10n, DailyRouteController route) =>
    [
      if (route.loadFailed)
        _Notice(text: l10n.issuesLoadError, icon: Icons.cloud_off)
      // Without any saved task, [noTasksCard] says it.
      else if (route.mayBeOld && (route.plan?.stops.isNotEmpty ?? false))
        _Notice(text: l10n.routeMayBeOld, icon: Icons.cloud_off),
      if (route.plan?.start.fromDepot ?? false)
        _Notice(text: l10n.routeFromDepot, icon: Icons.warehouse_outlined),
      if (route.leftOut > 0)
        _Notice(
          text: l10n.routeLeftOut(route.leftOut),
          icon: Icons.report_problem_outlined,
        ),
    ];

/// Instead of an empty route. Without a connection nobody knows whether there
/// are tasks, so it does not say "no open tasks".
Widget noTasksCard(AppLocalizations l10n, DailyRouteController route) =>
    route.mayBeOld && route.leftOut == 0
    ? MessageCard(icon: Icons.cloud_off, title: l10n.noSavedTasks)
    : MessageCard(icon: Icons.task_alt, title: l10n.noOpenTasks);

/// A notice under the map (start from the depot, stale data).
class _Notice extends StatelessWidget {
  const _Notice({required this.text, required this.icon});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) => IconRowCard(
    icon: icon,
    text: text,
    style: Theme.of(context).textTheme.bodyMedium,
    highlighted: true,
  );
}

/// A rounded card with an icon and one text. [highlighted] cards have the
/// calm color as background, so a notice does not look like the summary.
class IconRowCard extends StatelessWidget {
  const IconRowCard({
    super.key,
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
