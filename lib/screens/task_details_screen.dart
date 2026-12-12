import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../l10n/labels.dart';
import '../models/issue.dart';
import '../theme.dart';
import '../widgets/demo_snack_bar.dart';
import '../widgets/gradient_app_bar.dart';
import '../widgets/issue_type_icon.dart';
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
    final languageCode = Localizations.localeOf(context).languageCode;

    // Read the Issue that S-2 sent with Navigator.pushNamed(arguments: ...).
    final issue = ModalRoute.of(context)!.settings.arguments as Issue;

    return Scaffold(
      appBar: GradientAppBar(
        title: Text(l10n.taskDetailsTitle),
        actions: const [LanguageMenuButton()],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _IssueHeaderCard(issue: issue, languageCode: languageCode),
          const SizedBox(height: 12),
          PlaceholderBox(label: l10n.issuePhotos, icon: Icons.photo_library),
          const SizedBox(height: 12),
          PlaceholderBox(label: l10n.map, icon: Icons.map, minHeight: 140),
          const SizedBox(height: 12),
          // Grouped secondary actions.
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  OutlinedButton.icon(
                    onPressed: () =>
                        showDemoSnackBar(context, l10n.demoNoBackend),
                    icon: const Icon(Icons.navigation),
                    label: Text(l10n.navigateToTask),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () =>
                        showDemoSnackBar(context, l10n.demoNoBackend),
                    icon: const Icon(Icons.photo_camera),
                    label: Text(l10n.takeAfterPhoto),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      // The main action stays visible at the bottom.
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ElevatedButton.icon(
                onPressed: () => _finish(context, l10n.taskClosed),
                icon: const Icon(Icons.task_alt),
                label: Text(l10n.closeTask),
              ),
              TextButton(
                onPressed: () => _finish(context, l10n.demoNoBackend),
                child: Text(l10n.cantHandleNow),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Type, severity pill, reporters, waiting days, place and AI description.
class _IssueHeaderCard extends StatelessWidget {
  const _IssueHeaderCard({required this.issue, required this.languageCode});

  final Issue issue;
  final String languageCode;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final appColors = context.appColors;
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    Widget info(IconData icon, String text) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 20, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 4),
        Flexible(child: Text(text, style: muted)),
      ],
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: appColors.tealTint,
                  foregroundColor: appColors.onTealTint,
                  child: Icon(issue.type.icon),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        issue.type.label(l10n),
                        style: theme.textTheme.titleLarge,
                      ),
                      const SizedBox(height: 4),
                      SeverityLabel(severity: issue.severity),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 16,
              runSpacing: 6,
              children: [
                info(
                  Icons.people_outline,
                  l10n.reportersCount(issue.reportersCount),
                ),
                info(Icons.schedule, l10n.openedDaysAgo(issue.waitingDays)),
              ],
            ),
            const Divider(height: 24),
            // place is optional (display only); real issues may not have it.
            if (issue.place case final place?) ...[
              info(Icons.location_on_outlined, place),
              const SizedBox(height: 8),
            ],
            Text(
              issue.descriptionFor(languageCode),
              style: theme.textTheme.bodyLarge,
            ),
          ],
        ),
      ),
    );
  }
}
