import 'package:material_ui/material_ui.dart';

import '../../theme.dart';

/// The title of one section of the tab "Status and tasks" (S-8, SF-17), in
/// the color of its status, with the number of issues in it.
class StatusSectionHeader extends StatelessWidget {
  const StatusSectionHeader({
    super.key,
    required this.title,
    required this.count,
    required this.colors,
    this.hint,
  });

  final String title;
  final int count;
  final StatusColors colors;

  /// A line that explains what the section means.
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Read as one: "Planned, 3", and a screen reader can jump to it.
        MergeSemantics(
          child: Semantics(
            header: true,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: colors.background,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: colors.accent),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: colors.foreground,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '$count',
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: colors.foreground,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (hint case final hint?)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
            child: Text(
              hint,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: context.appColors.mutedText,
              ),
            ),
          ),
      ],
    );
  }
}
