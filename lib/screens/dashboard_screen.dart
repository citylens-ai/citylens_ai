import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../data/mock_data.dart';
import '../l10n/app_localizations.dart';
import '../l10n/labels.dart';
import '../widgets/app_drawer.dart';
import '../widgets/demo_snack_bar.dart';
import '../widgets/language_menu_button.dart';
import '../widgets/metric_card.dart';
import '../widgets/placeholder_box.dart';

/// S-8: manager dashboard (manager home). The daily route (S-2) and task
/// details (S-5) are reached from the Drawer.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  static final DateFormat _dateFormat = DateFormat('d.M');

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    void showDemo() => showDemoSnackBar(context, l10n.demoNoBackend);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.dashboardTitle),
        actions: const [LanguageMenuButton()],
      ),
      drawer: const AppDrawer(),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Filters (prototype: they do not filter yet).
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final label in [
                l10n.typeLabel,
                l10n.severityLabel,
                l10n.statusLabel,
              ])
                ActionChip(
                  avatar: const Icon(Icons.arrow_drop_down),
                  label: Text(label),
                  onPressed: showDemo,
                ),
            ],
          ),
          const SizedBox(height: 12),
          PlaceholderBox(label: l10n.issuesMap, icon: Icons.map),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: MetricCard(
                  value: mockAvgResponseDays.toStringAsFixed(1),
                  label: l10n.metricResponseDays,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: MetricCard(
                  value: '$mockOpenIssues',
                  label: l10n.metricOpen,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: MetricCard(
                  value: '$mockApprovedPercent%',
                  label: l10n.metricApproved,
                ),
              ),
            ],
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.date_range),
              title: Text(
                l10n.dateRange(
                  _dateFormat.format(mockRangeFrom),
                  _dateFormat.format(mockRangeTo),
                ),
              ),
              trailing: const Icon(Icons.arrow_drop_down),
              onTap: showDemo,
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.place),
              title: Text(l10n.repeatedPlaces),
              subtitle: Text(
                l10n.repeatedPlaceLine(
                  mockRepeatedPlace,
                  mockRepeatedType.label(l10n),
                  mockRepeatedCount,
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: OutlinedButton.icon(
            onPressed: showDemo,
            icon: const Icon(Icons.priority_high),
            label: Text(l10n.markUrgent),
          ),
        ),
      ),
    );
  }
}
