import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../data/app_services.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../../models/issue.dart';
import '../appearance/appearance_button.dart';
import 'report.dart';
import 'report_repository.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/demo_snack_bar.dart';
import '../../widgets/issue_type_icon.dart';
import '../../widgets/language_menu_button.dart';
import '../../widgets/notice_box.dart';
import '../../widgets/plain_header.dart';

/// S-6 in edit mode (FR-31): S-7 opens S-6 with a [Report] as route
/// `arguments`; the resident edits that report (type and description only).
/// After "Save changes" it closes and returns true (SF-19).
///
/// The issue is read live: when the crew starts to work on it, or another
/// resident joins it, the screen says at once what cannot be changed.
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

  StreamSubscription<Issue?>? _watching;

  /// Null until it is loaded.
  Issue? _issue;
  bool _typeRefused = false;
  bool _lockRefused = false;
  bool _isSaving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Without it (an error) the type stays locked; saving still checks.
    _watching ??= AppServices.of(context).issues
        .watchIssue(widget.original.issueId)
        .listen(
          (issue) => setState(() {
            _issue = issue;
            if (!_mayChangeType) _type = widget.original.type;
          }),
          onError: (Object e) => debugPrint('Issue did not load: $e'),
        );
  }

  bool get _isLocked =>
      _lockRefused ||
      (_issue != null && _issue!.status != IssueStatus.received);

  bool get _mayChangeType {
    final issue = _issue;
    return issue != null &&
        !_typeRefused &&
        !_isLocked &&
        canChangeType(widget.original, issue);
  }

  @override
  void dispose() {
    _watching?.cancel();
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
    return text.isNotEmpty && changed && !_isLocked && !_isSaving;
  }

  Future<void> _saveChanges() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _isSaving = true);
    EditOutcome? outcome;
    try {
      outcome = await AppServices.of(context).reports.edit(
        widget.original,
        type: _type,
        description: _descriptionController.text.trim(),
      );
    } catch (e) {
      debugPrint('A report was not changed: $e');
    }
    if (!mounted) return;
    if (outcome == EditOutcome.saved) {
      Navigator.pop(context, true);
      return;
    }
    setState(() {
      _isSaving = false;
      // The notice in the form says why.
      if (outcome == EditOutcome.locked) _lockRefused = true;
      if (outcome == EditOutcome.typeLocked) {
        _typeRefused = true;
        _type = widget.original.type;
      }
    });
    if (outcome == null) showDemoSnackBar(context, l10n.changesNotSaved);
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
            isLoading: _isSaving,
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
        if (_isLocked) ...[
          NoticeBox(
            icon: Icons.lock_outline,
            text: _issue?.noRepair ?? false
                ? l10n.reportNoRepairTooltip
                : _issue?.status == IssueStatus.fixed
                ? l10n.reportFixedTooltip
                : l10n.reportLockedTooltip,
            needsAttention: true,
          ),
          const SizedBox(height: 12),
        ] else if (_issue != null && !_mayChangeType) ...[
          NoticeBox(icon: Icons.lock_outline, text: l10n.reportTypeLocked),
          const SizedBox(height: 12),
        ],
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DropdownButtonFormField<IssueType>(
                  // Shows the old type again when it was locked meanwhile.
                  key: ValueKey(_mayChangeType),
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
                  onChanged: _mayChangeType && !_isSaving
                      ? (value) => setState(() => _type = value!)
                      : null,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _descriptionController,
                  readOnly: _isLocked || _isSaving,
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
