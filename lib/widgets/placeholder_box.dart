import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Soft teal box that stands in for a map, camera preview or photo in the prototype.
class PlaceholderBox extends StatelessWidget {
  const PlaceholderBox({
    super.key,
    required this.label,
    required this.icon,
    this.minHeight = 180,
    this.child,
  });

  final String label;
  final IconData icon;

  /// Minimum height. The box grows if the text is scaled up.
  final double minHeight;

  /// Optional extra content under the label (for example numbered map stops).
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      constraints: BoxConstraints(minHeight: minHeight),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.tealTint,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.onTealTint.withValues(alpha: 0.2)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 40, color: colors.onTealTint),
          const SizedBox(height: 8),
          Text(
            label,
            textAlign: TextAlign.center,
            style: textTheme.bodyLarge?.copyWith(color: colors.onTealTint),
          ),
          if (child != null) ...[const SizedBox(height: 8), child!],
        ],
      ),
    );
  }
}
