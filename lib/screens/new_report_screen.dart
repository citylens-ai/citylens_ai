import 'package:material_ui/material_ui.dart';

import '../data/mock_data.dart';
import '../l10n/app_localizations.dart';
import '../l10n/labels.dart';
import '../models/issue.dart';
import '../routes.dart';
import '../widgets/ai_badge.dart';
import '../widgets/app_drawer.dart';
import '../widgets/demo_snack_bar.dart';
import '../widgets/gradient_app_bar.dart';
import '../widgets/issue_type_icon.dart';
import '../widgets/language_menu_button.dart';
import '../widgets/placeholder_box.dart';

/// S-6: a resident reports an issue with one photo (resident home).
/// The type and description are the AI suggestion; the resident can change them.
class NewReportScreen extends StatelessWidget {
  const NewReportScreen({super.key});

  void _sendReport(BuildContext context) {
    showDemoSnackBar(context, AppLocalizations.of(context).reportSent);
    Navigator.pushNamed(context, AppRoutes.myReports);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final languageCode = Localizations.localeOf(context).languageCode;

    return Scaffold(
      appBar: GradientAppBar(
        title: Text(l10n.newReportTitle),
        actions: const [LanguageMenuButton()],
      ),
      drawer: const AppDrawer(),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          PlaceholderBox(
            label: l10n.cameraPreview,
            icon: Icons.photo_camera,
            minHeight: 220,
          ),
          const SizedBox(height: 12),
          // Everything in this card comes from the AI and can be changed.
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AiBadge(label: l10n.aiSuggestion),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<IssueType>(
                    isExpanded: true,
                    initialValue: mockSuggestedType,
                    decoration: InputDecoration(labelText: l10n.typeLabel),
                    items: [
                      for (final type in IssueType.values)
                        DropdownMenuItem(
                          value: type,
                          child: Row(
                            children: [
                              Icon(type.icon, color: theme.colorScheme.primary),
                              const SizedBox(width: 8),
                              Flexible(child: Text(type.label(l10n))),
                            ],
                          ),
                        ),
                    ],
                    // Prototype: the choice is not saved anywhere yet.
                    onChanged: (_) {},
                  ),
                  const SizedBox(height: 8),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      l10n.descriptionLabel,
                      style: theme.textTheme.titleSmall,
                    ),
                    subtitle: Text(
                      mockSuggestedDescription(languageCode),
                      style: theme.textTheme.bodyLarge,
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.edit),
                      color: theme.colorScheme.primary,
                      tooltip: l10n.editDescription,
                      onPressed: () =>
                          showDemoSnackBar(context, l10n.demoNoBackend),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.location_on),
              title: Text(l10n.locationDetected),
              trailing: TextButton(
                onPressed: () => showDemoSnackBar(context, l10n.demoNoBackend),
                child: Text(l10n.changeLocation),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ElevatedButton.icon(
                onPressed: () => _sendReport(context),
                icon: const Icon(Icons.send),
                label: Text(l10n.sendReport),
              ),
              TextButton(
                onPressed: () =>
                    Navigator.pushNamed(context, AppRoutes.myReports),
                child: Text(l10n.myReportsTitle),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
