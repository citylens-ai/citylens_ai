import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../data/mock_data.dart';
import '../l10n/app_localizations.dart';
import '../l10n/labels.dart';
import '../routes.dart';
import '../theme.dart';
import '../widgets/app_drawer.dart';
import '../widgets/gradient_app_bar.dart';
import '../widgets/issue_type_icon.dart';
import '../widgets/language_menu_button.dart';
import '../widgets/status_chip.dart';

/// S-7: the resident's own reports and their status.
class MyReportsScreen extends StatelessWidget {
  const MyReportsScreen({super.key});

  /// Day.month, like "12.11" in the wireframes.
  static final DateFormat _dateFormat = DateFormat('d.M');

  void _openNewReport(BuildContext context) {
    // Usually we came here from S-6, so just go back to it.
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      Navigator.pushReplacementNamed(context, AppRoutes.newReport);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final appColors = context.appColors;

    return Scaffold(
      appBar: GradientAppBar(
        title: Text(l10n.myReportsTitle),
        actions: const [LanguageMenuButton()],
      ),
      drawer: const AppDrawer(),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final report in mockMyReports)
            Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: appColors.tealTint,
                  foregroundColor: appColors.onTealTint,
                  child: Icon(report.type.icon),
                ),
                title: Text(
                  report.type.label(l10n),
                  style: theme.textTheme.titleMedium,
                ),
                // Wrap: the chip moves under the date at 130% text.
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.calendar_today_outlined,
                            size: 18,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 4),
                          Text(_dateFormat.format(report.date)),
                        ],
                      ),
                      StatusChip(status: report.status),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ElevatedButton.icon(
            onPressed: () => _openNewReport(context),
            icon: const Icon(Icons.add),
            label: Text(l10n.newReportTitle),
          ),
        ),
      ),
    );
  }
}
