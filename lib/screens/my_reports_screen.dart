import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../data/mock_data.dart';
import '../l10n/app_localizations.dart';
import '../l10n/labels.dart';
import '../routes.dart';
import '../widgets/app_drawer.dart';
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

    return Scaffold(
      appBar: AppBar(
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
                title: Text(
                  '${report.type.label(l10n)} · '
                  '${_dateFormat.format(report.date)}',
                ),
                subtitle: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: StatusChip(status: report.status),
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
