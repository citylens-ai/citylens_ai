import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../../models/issue.dart';
import '../../theme.dart';
import '../../widgets/issue_type_icon.dart';
import '../../widgets/notice_box.dart';
import 'material_labels.dart';
import 'materials.dart';
import 'shift_controller.dart';

/// "What to take" (FR-44): the materials for the tasks of the route, each with
/// a "taken" mark. Shown on S-10, and again on S-2 during the shift.
class MaterialsList extends StatelessWidget {
  const MaterialsList({super.key, required this.tasks, required this.shifts});

  /// The type of every task of the route.
  final List<IssueType> tasks;
  final ShiftController shifts;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final needs = materialsFor(tasks);
    final without = tasksWithoutMaterials(tasks);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(l10n.materialsTitle, style: theme.textTheme.titleMedium),
        ),
        const SizedBox(height: 8),
        if (tasks.isEmpty) Text(l10n.noOpenTasks),
        if (needs.isNotEmpty) ...[
          NoticeBox(text: l10n.materialsEstimate),
          const SizedBox(height: 4),
          for (final need in needs)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: shifts.hasTaken(need),
              onChanged: (taken) =>
                  shifts.setTaken(need, isTaken: taken ?? false),
              title: Text(need.material.label(l10n)),
              subtitle: Text(
                '${need.material.unit.quantity(l10n, need.quantity)}\n'
                '${l10n.materialForTasks(need.type.label(l10n), need.tasks)}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: context.appColors.mutedText,
                ),
              ),
              secondary: Icon(need.type.icon, color: theme.colorScheme.primary),
            ),
        ],
        if (without > 0) ...[
          if (needs.isNotEmpty) const SizedBox(height: 8),
          NoticeBox(text: l10n.materialsOther(without)),
        ],
      ],
    );
  }
}
