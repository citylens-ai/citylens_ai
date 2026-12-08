import 'package:material_ui/material_ui.dart';

import '../data/mock_data.dart';
import '../l10n/app_localizations.dart';
import '../l10n/labels.dart';
import '../models/issue.dart';
import '../models/report.dart';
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
///
/// Edit mode: when S-7 opens this screen with a [Report] as route `arguments`,
/// the resident edits that report (type and description only) and
/// "Save changes" returns the updated report with Navigator.pop.
///
/// StatefulWidget: the screen keeps data that changes while it is open
/// (the chosen type and the description text field).
class NewReportScreen extends StatefulWidget {
  const NewReportScreen({super.key});

  @override
  State<NewReportScreen> createState() => _NewReportScreenState();
}

class _NewReportScreenState extends State<NewReportScreen> {
  /// Max length of the description in edit mode.
  static const int _maxDescriptionLength = 200;

  /// The report being edited, or null for a new report.
  Report? _original;
  late IssueType _type;

  /// Holds the text of the description field. It must be disposed.
  final TextEditingController _descriptionController = TextEditingController();
  bool _initialized = false;

  bool get _isEditMode => _original != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Route arguments need `context`, which is not ready in initState.
    // didChangeDependencies runs right after it (and again later), so the
    // flag makes sure we read the arguments only once.
    if (_initialized) return;
    _initialized = true;
    _original = ModalRoute.of(context)?.settings.arguments as Report?;
    _type = _original?.type ?? mockSuggestedType;
    _descriptionController.text = _original?.description ?? '';
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  /// Save is enabled only when the description is not empty AND something
  /// really changed (type or trimmed description).
  bool get _canSave {
    final original = _original;
    if (original == null) return false;
    final text = _descriptionController.text.trim();
    final changed =
        _type != original.type || text != original.description.trim();
    return text.isNotEmpty && changed;
  }

  void _sendReport() {
    showDemoSnackBar(context, AppLocalizations.of(context).reportSent);
    Navigator.pushNamed(context, AppRoutes.myReports);
  }

  /// Closes the screen and returns the updated report to S-7.
  void _saveChanges() {
    Navigator.pop(
      context,
      _original!.copyWith(
        type: _type,
        description: _descriptionController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final languageCode = Localizations.localeOf(context).languageCode;

    return Scaffold(
      appBar: GradientAppBar(
        title: Text(_isEditMode ? l10n.editReportTitle : l10n.newReportTitle),
        actions: const [LanguageMenuButton()],
      ),
      // Edit mode is a sub-screen: no Drawer, so the AppBar shows a back arrow.
      drawer: _isEditMode ? null : const AppDrawer(),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          PlaceholderBox(
            label: _isEditMode ? l10n.issuePhotos : l10n.cameraPreview,
            icon: _isEditMode ? Icons.photo : Icons.photo_camera,
            minHeight: _isEditMode ? 160 : 220,
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // In edit mode the values are the resident's, not the AI's.
                  if (!_isEditMode) ...[
                    AiBadge(label: l10n.aiSuggestion),
                    const SizedBox(height: 12),
                  ],
                  DropdownButtonFormField<IssueType>(
                    isExpanded: true,
                    initialValue: _type,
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
                    // setState rebuilds the screen, so the Save button
                    // re-checks whether something changed.
                    onChanged: (value) => setState(() => _type = value!),
                  ),
                  const SizedBox(height: 12),
                  if (_isEditMode)
                    TextField(
                      controller: _descriptionController,
                      maxLength: _maxDescriptionLength,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.done,
                      decoration: InputDecoration(
                        labelText: l10n.descriptionLabel,
                      ),
                      onChanged: (_) => setState(() {}),
                    )
                  else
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
              // Location is read-only in edit mode (the 30 m merge uses it).
              trailing: _isEditMode
                  ? null
                  : TextButton(
                      onPressed: () =>
                          showDemoSnackBar(context, l10n.demoNoBackend),
                      child: Text(l10n.changeLocation),
                    ),
            ),
          ),
          if (_isEditMode)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.fixedFieldsHint,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: _isEditMode
              ? ElevatedButton.icon(
                  // null onPressed = disabled button.
                  onPressed: _canSave ? _saveChanges : null,
                  icon: const Icon(Icons.save_outlined),
                  label: Text(l10n.saveChanges),
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ElevatedButton.icon(
                      onPressed: _sendReport,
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
