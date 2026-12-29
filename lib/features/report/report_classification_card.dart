import 'package:material_ui/material_ui.dart';

import 'classification.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../../models/issue.dart';
import 'report.dart';
import 'new_report_controller.dart';
import 'severity_picker.dart';
import '../../theme.dart';
import '../../widgets/ai_badge.dart';
import '../../widgets/issue_type_icon.dart';
import '../../widgets/notice_box.dart';
import '../../widgets/severity_label.dart';

/// S-6: the AI suggestion (FR-5), the type the resident can change, the
/// severity (only shown when it is from the AI) and the description.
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
    final suggestion = controller.suggestion;
    final message = _message(l10n);
    final editable = controller.step == ReportStep.ready;
    final fromAi =
        suggestion != null && suggestion.level != SuggestionLevel.manual;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Wrap: the badge moves under the title when there is no room.
            Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  l10n.reportDetailsTitle,
                  style: theme.textTheme.titleMedium,
                ),
                if (fromAi) AiBadge(label: l10n.aiSuggestion),
              ],
            ),
            const SizedBox(height: 12),
            if (controller.classifying)
              NoticeBox(text: l10n.classifyingPhoto, isWorking: true)
            else ...[
              if (message != null) ...[
                NoticeBox(
                  text: message,
                  // No AI answer is not the resident's problem: calm color.
                  needsAttention:
                      controller.outcome is! ClassificationUnavailable,
                ),
                const SizedBox(height: 12),
              ],
              Text(
                controller.type == null ? l10n.chooseType : l10n.typeLabel,
                style: theme.textTheme.titleSmall,
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final type in IssueType.values)
                    ChoiceChip(
                      // The chosen one shows a check mark in this place.
                      avatar: controller.type == type ? null : Icon(type.icon),
                      label: Text(type.label(l10n)),
                      checkmarkColor: context.appColors.onCalmTint,
                      selected: controller.type == type,
                      onSelected: editable
                          ? (_) => controller.setType(type)
                          : null,
                    ),
                ],
              ),
              const SizedBox(height: 12),
              // A severity from the AI is only shown. Without one the resident
              // may choose, but does not have to.
              if (controller.classificationPending)
                SeverityPicker(
                  severity: controller.severity,
                  onChanged: controller.canChooseSeverity
                      ? controller.setSeverity
                      : null,
                )
              else
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: SeverityLabel(severity: controller.severity),
                ),
              const SizedBox(height: 16),
              // The label is above the field: inside it, it would shrink
              // below 16 px. Semantics gives it to a screen reader too.
              ExcludeSemantics(
                child: Text(
                  l10n.descriptionLabel,
                  style: theme.textTheme.titleSmall,
                ),
              ),
              const SizedBox(height: 8),
              Semantics(
                label: l10n.descriptionLabel,
                child: TextField(
                  controller: controller.description,
                  enabled: editable,
                  maxLength: Report.maxDescriptionLength,
                  minLines: 2,
                  maxLines: 4,
                  textInputAction: TextInputAction.done,
                  // With the keyboard open: the label above, the counter below.
                  scrollPadding: const EdgeInsets.fromLTRB(20, 48, 20, 56),
                  decoration: InputDecoration(
                    errorText: controller.descriptionMissing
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
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
