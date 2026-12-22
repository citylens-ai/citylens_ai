import 'package:material_ui/material_ui.dart';

import 'classification.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../../models/issue.dart';
import 'report.dart';
import 'new_report_controller.dart';
import '../../widgets/ai_badge.dart';
import '../../widgets/issue_type_icon.dart';

/// S-6: the AI suggestion (FR-5), the type the resident can change, the
/// severity and the description.
///
/// The types are chips that are always visible, so a "?" suggestion or a
/// manual choice is one tap (PRD section 11: "the type list is open").
class ReportClassificationCard extends StatelessWidget {
  const ReportClassificationCard({super.key, required this.controller});

  final NewReportController controller;

  /// The message about the AI answer, or null when it was sure.
  String? _message(AppLocalizations l10n) => switch (controller.outcome) {
    null => null,
    ClassificationSuggestion(level: SuggestionLevel.confident) => null,
    ClassificationSuggestion(level: SuggestionLevel.unsure) => l10n.aiUnsure,
    ClassificationSuggestion(level: SuggestionLevel.manual) => l10n.aiManual,
    NoIssueFound() => l10n.aiNoIssue,
    ClassificationUnavailable() => l10n.aiUnavailable,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    if (controller.classifying) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const SizedBox.square(
                dimension: 24,
                child: CircularProgressIndicator(strokeWidth: 3),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  l10n.classifyingPhoto,
                  style: theme.textTheme.bodyLarge,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final suggestion = controller.suggestion;
    final message = _message(l10n);
    final editable = controller.step == ReportStep.ready;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (suggestion != null &&
                suggestion.level != SuggestionLevel.manual) ...[
              AiBadge(label: l10n.aiSuggestion),
              const SizedBox(height: 12),
            ],
            if (message != null) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline, color: theme.colorScheme.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(message, style: theme.textTheme.bodyLarge),
                  ),
                ],
              ),
              const SizedBox(height: 12),
            ],
            Text(
              controller.type == null ? l10n.chooseType : l10n.typeLabel,
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final type in IssueType.values)
                  ChoiceChip(
                    avatar: Icon(type.icon),
                    label: Text(type.label(l10n)),
                    selected: controller.type == type,
                    onSelected: editable
                        ? (_) => controller.setType(type)
                        : null,
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              controller.classificationPending
                  ? l10n.classificationPending
                  : l10n.severityValue(controller.severity),
              style: theme.textTheme.bodyLarge,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller.description,
              enabled: editable,
              maxLength: Report.maxDescriptionLength,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(labelText: l10n.descriptionLabel),
            ),
          ],
        ),
      ),
    );
  }
}
