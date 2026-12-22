import 'package:material_ui/material_ui.dart';

/// A big number with a short label under it (S-8 dashboard),
/// with an optional icon and accent color.
class MetricCard extends StatelessWidget {
  const MetricCard({
    super.key,
    required this.value,
    required this.label,
    this.icon,
    this.accentColor,
  });

  final String value;
  final String label;
  final IconData? icon;

  /// Color of the icon, its soft circle and the top bar.
  /// Defaults to the theme's primary color.
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = accentColor ?? theme.colorScheme.primary;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Colored accent bar on top of the card.
          ColoredBox(color: accent, child: const SizedBox(height: 4)),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 12, 8, 12),
            child: Column(
              children: [
                if (icon != null) ...[
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: accent.withValues(alpha: 0.12),
                    child: Icon(icon, color: accent),
                  ),
                  const SizedBox(height: 8),
                ],
                Text(
                  value,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
