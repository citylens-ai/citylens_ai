import 'package:material_ui/material_ui.dart';

import '../data/mock_data.dart';
import '../l10n/app_localizations.dart';
import '../routes.dart';
import '../theme.dart';
import '../widgets/app_drawer.dart';
import '../widgets/gradient_app_bar.dart';
import '../widgets/language_menu_button.dart';
import '../widgets/placeholder_box.dart';
import '../widgets/task_card.dart';

/// S-2: the crew's daily route (crew home). The manager can open it too.
class DailyRouteScreen extends StatelessWidget {
  const DailyRouteScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final appColors = context.appColors;
    const issues = mockRouteIssues;

    return Scaffold(
      appBar: GradientAppBar(
        title: Text(l10n.dailyRouteTitle),
        actions: const [LanguageMenuButton()],
      ),
      drawer: const AppDrawer(),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          PlaceholderBox(
            label: l10n.map,
            icon: Icons.map,
            // Numbered stops in the severity color, like on the real map.
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              alignment: WrapAlignment.center,
              children: [
                for (final (index, issue) in issues.indexed)
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: appColors.severityColor(issue.severity),
                    foregroundColor: appColors.onSeverityColor(issue.severity),
                    child: Text('${index + 1}'),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Highlighted route summary.
          Card(
            color: appColors.tealTint,
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: theme.colorScheme.primary,
                foregroundColor: theme.colorScheme.onPrimary,
                child: const Icon(Icons.route),
              ),
              title: Text(
                l10n.routeSummary(
                  issues.length,
                  mockRouteKm,
                  mockRouteDuration,
                ),
                style: theme.textTheme.titleMedium?.copyWith(
                  color: appColors.onTealTint,
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          for (final (index, issue) in issues.indexed)
            TaskCard(
              number: index + 1,
              issue: issue,
              // Pass the tapped issue to S-5 through `arguments`.
              onTap: () => Navigator.pushNamed(
                context,
                AppRoutes.taskDetails,
                arguments: issue,
              ),
            ),
        ],
      ),
      // Fixed at the bottom of the screen, outside the scrolling list.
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
