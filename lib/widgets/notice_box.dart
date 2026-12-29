import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// A message inside a card: a rounded box with an icon (or a spinner while
/// something is running) and one text.
class NoticeBox extends StatelessWidget {
  const NoticeBox({
    super.key,
    required this.text,
    this.icon = Icons.info_outline,
    this.isWorking = false,
    this.needsAttention = false,
  });

  final String text;
  final IconData icon;

  /// Shows a spinner instead of [icon].
  final bool isWorking;

  /// Terracotta instead of the calm color: the user has to do something.
  final bool needsAttention;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final foreground = needsAttention
        ? colors.onUrgentBadge
        : colors.onCalmTint;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: needsAttention ? colors.urgentBadge : colors.calmTint,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: needsAttention ? colors.urgentAccent : colors.calmAccent,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox.square(
            dimension: 24,
            child: isWorking
                ? CircularProgressIndicator(strokeWidth: 3, color: foreground)
                : Icon(icon, color: foreground),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: foreground),
            ),
          ),
        ],
      ),
    );
  }
}
