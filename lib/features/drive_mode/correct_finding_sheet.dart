import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../../models/issue.dart';
import '../../theme.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/issue_type_icon.dart';
import '../report/severity_picker.dart';
import 'drive_finding.dart';

/// The worker corrects the type and the severity that the AI chose (FR-18).
/// Returns the corrected finding, or null when nothing was saved. Approving
/// stays a separate step on S-4.
Future<DriveFinding?> showCorrectFindingSheet(
  BuildContext context,
  DriveFinding finding,
) => showModalBottomSheet<DriveFinding>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (context) => _CorrectFindingSheet(finding: finding),
);

class _CorrectFindingSheet extends StatefulWidget {
  const _CorrectFindingSheet({required this.finding});

  final DriveFinding finding;

  @override
  State<_CorrectFindingSheet> createState() => _CorrectFindingSheetState();
}

class _CorrectFindingSheetState extends State<_CorrectFindingSheet> {
  late IssueType _type = widget.finding.type;
  late int _severity = widget.finding.severity;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            Text(
              l10n.correctFinding,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            DropdownButtonFormField<IssueType>(
              isExpanded: true,
              initialValue: _type,
              decoration: InputDecoration(labelText: l10n.typeLabel),
              items: [
                for (final type in IssueType.values)
                  DropdownMenuItem(
                    value: type,
                    child: Row(
                      spacing: 8,
                      children: [
                        Icon(type.icon, color: context.appColors.primaryInk),
                        Flexible(child: Text(type.label(l10n))),
                      ],
                    ),
                  ),
              ],
              onChanged: (type) => setState(() => _type = type!),
            ),
            SeverityPicker(
              title: l10n.severityLabel,
              severity: _severity,
              onChanged: (level) => setState(() => _severity = level),
            ),
            PrimaryButton(
              label: l10n.saveChanges,
              onPressed: () => Navigator.pop(
                context,
                widget.finding.corrected(type: _type, severity: _severity),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
