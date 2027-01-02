import 'package:material_ui/material_ui.dart';

import '../../theme.dart';

/// One number of the metrics tab (S-8): an icon in a colored tile, the number,
/// and what it counts.
class MetricCard extends StatelessWidget {
  const MetricCard({
    super.key,
    required this.value,
    required this.label,
    required this.icon,
    required this.colors,
    this.note,
  });

  final String value;
  final String label;
  final IconData icon;

  /// The colors of the icon tile.
  final StatusColors colors;

  /// A short explanation under the label.
  final String? note;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        // Read as one: "7, open".
        child: MergeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: colors.background,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colors.accent),
                ),
                child: Icon(icon, size: 24, color: colors.foreground),
              ),
              const SizedBox(height: 12),
              Text(
                value,
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(label, style: theme.textTheme.titleSmall),
              if (note case final note?) ...[
                const SizedBox(height: 4),
                Text(
                  note,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: context.appColors.mutedText,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Two cards in a row, both as tall as the taller one.
class MetricCardPair extends StatelessWidget {
  const MetricCardPair(this.first, this.second, {super.key});

  final MetricCard first;
  final MetricCard second;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: first),
        const SizedBox(width: 12),
        Expanded(child: second),
      ],
    ),
  );
}
