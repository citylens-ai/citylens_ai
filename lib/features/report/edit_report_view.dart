import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../../models/issue.dart';
import '../appearance/appearance_button.dart';
import 'report.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/issue_type_icon.dart';
import '../../widgets/language_menu_button.dart';
import '../../widgets/placeholder_box.dart';
import '../../widgets/plain_header.dart';

/// S-6 in edit mode (FR-31): S-7 opens S-6 with a [Report] as route
/// `arguments`; the resident edits that report (type and description only)
/// and "Save changes" returns the updated report with Navigator.pop.
///
/// Still on S-7's demo data: real edit and delete come in M4 (SF-2 doc,
/// section 10).
class EditReportView extends StatefulWidget {
  const EditReportView({super.key, required this.original});

  final Report original;

  @override
  State<EditReportView> createState() => _EditReportViewState();
}

class _EditReportViewState extends State<EditReportView> {
  late IssueType _type = widget.original.type;

  /// Holds the text of the description field. It must be disposed.
  late final TextEditingController _descriptionController =
      TextEditingController(text: widget.original.description);

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  /// Save is enabled only when the description is not empty AND something
  /// really changed (type or trimmed description).
  bool get _canSave {
    final original = widget.original;
    final text = _descriptionController.text.trim();
    final changed =
        _type != original.type || text != original.description.trim();
    return text.isNotEmpty && changed;
  }

  /// Closes the screen and returns the updated report to S-7.
  void _saveChanges() {
    Navigator.pop(
      context,
      widget.original.copyWith(
        type: _type,
        description: _descriptionController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      body: Column(
        children: [
          // A sub-screen: "back" instead of the side menu.
          PlainHeader(
            title: l10n.editReportTitle,
            leading: const BackButton(),
            actions: const [
              AppearanceButton(),
              LanguageMenuButton(iconOnly: true),
            ],
          ),
          Expanded(child: _form(l10n, theme)),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: PrimaryButton(
            label: l10n.saveChanges,
            icon: Icons.save_outlined,
            // null onPressed = disabled button.
            onPressed: _canSave ? _saveChanges : null,
          ),
        ),
      ),
    );
  }

  Widget _form(AppLocalizations l10n, ThemeData theme) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      children: [
        PlaceholderBox(
          label: l10n.issuePhotos,
          icon: Icons.photo,
          minHeight: 160,
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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
                TextField(
                  controller: _descriptionController,
                  maxLength: Report.maxDescriptionLength,
                  minLines: 1,
                  maxLines: 4,
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(
                    labelText: l10n.descriptionLabel,
                    errorText:
                        Report.lacksDescription(
                          _type,
                          _descriptionController.text,
                        )
                        ? l10n.descriptionRequired
                        : null,
                    errorMaxLines: 3,
                    errorStyle: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                    counterStyle: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ],
            ),
          ),
        ),
        // Location is read-only in edit mode (the 30 m merge uses it).
        Card(
          child: ListTile(
            leading: const Icon(Icons.location_on),
            title: Text(l10n.locationDetected),
          ),
        ),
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
    );
  }
}
