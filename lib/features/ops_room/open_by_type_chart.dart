import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../../models/issue.dart';
import '../../theme.dart';
import '../../widgets/issue_type_icon.dart';

/// Open issues by type (S-8, metrics): one bar per type, compared with the
/// most common type. The number is always written, and a type without issues
/// has no bar.
class OpenByTypeChart extends StatelessWidget {
  const OpenByTypeChart({super.key, required this.counts});

  /// Every type is present, also with 0.
  final Map<IssueType, int> counts;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final highest = counts.values.fold(1, max);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.openByTypeTitle, style: theme.textTheme.titleMedium),
            for (final type in IssueType.values) ...[
              const SizedBox(height: 14),
              // Read as one: "Pothole, 4".
              MergeSemantics(
                child: Column(
                  children: [
                    Row(
                      children: [
                        Icon(type.icon, color: theme.colorScheme.primary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            type.label(l10n),
                            style: theme.textTheme.bodyMedium,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${counts[type]}',
                          style: theme.textTheme.titleMedium,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    _Bar(share: counts[type]! / highest),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.share});

  /// 0..1 of the full width.
  final double share;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      height: 12,
      alignment: AlignmentDirectional.centerStart,
      decoration: ShapeDecoration(
        color: colors.canvas,
        shape: const StadiumBorder(),
      ),
      child: FractionallySizedBox(
        key: const ValueKey('bar'),
        widthFactor: share,
        heightFactor: 1,
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: colors.calmAccent,
            shape: const StadiumBorder(),
          ),
        ),
      ),
    );
  }
}
