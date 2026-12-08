import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../l10n/labels.dart';
import '../models/issue.dart';
import '../widgets/demo_snack_bar.dart';
import '../widgets/language_menu_button.dart';
import '../widgets/placeholder_box.dart';
import '../widgets/severity_label.dart';

/// S-5: details of one task. Receives the tapped [Issue] as route `arguments`.
class TaskDetailsScreen extends StatelessWidget {
  const TaskDetailsScreen({super.key});

  /// Shows a message and returns to the previous screen.
  void _finish(BuildContext context, String message) {
    showDemoSnackBar(context, message);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final languageCode = Localizations.localeOf(context).languageCode;

    // Read the Issue that S-2 sent with Navigator.pushNamed(arguments: ...).
    final issue = ModalRoute.of(context)!.settings.arguments as Issue;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.taskDetailsTitle),
        actions: const [LanguageMenuButton()],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          PlaceholderBox(label: l10n.issuePhotos, icon: Icons.photo_library),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    children: [
                      Text(
                        issue.type.label(l10n),
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SeverityLabel(severity: issue.severity),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${l10n.reportersCount(issue.reportersCount)} · '
                    '${l10n.openedDaysAgo(issue.waitingDays)}',
                  ),
                  const SizedBox(height: 8),
                  Text(issue.place, style: textTheme.bodyLarge),
                  Text(issue.descriptionFor(languageCode)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          PlaceholderBox(label: l10n.map, icon: Icons.map, minHeight: 140),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => showDemoSnackBar(context, l10n.demoNoBackend),
            icon: const Icon(Icons.navigation),
            label: Text(l10n.navigateToTask),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => showDemoSnackBar(context, l10n.demoNoBackend),
            icon: const Icon(Icons.photo_camera),
            label: Text(l10n.takeAfterPhoto),
          ),
          const SizedBox(height: 8),
          ElevatedButton(
            onPressed: () => _finish(context, l10n.taskClosed),
            child: Text(l10n.closeTask),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => _finish(context, l10n.demoNoBackend),
            child: Text(l10n.cantHandleNow),
          ),
        ],
      ),
    );
  }
}
