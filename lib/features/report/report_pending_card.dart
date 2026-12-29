import 'package:material_ui/material_ui.dart';

import '../../theme.dart';

/// S-6 before the photo: a part of the report that is filled in later, with
/// one line that says so. It has no controls, so nothing can be chosen.
class ReportPendingCard extends StatelessWidget {
  const ReportPendingCard({
    super.key,
    required this.icon,
    required this.title,
    required this.text,
  });

  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    final muted = context.appColors.mutedText;
    final theme = Theme.of(context).textTheme;
    // MergeSemantics: a screen reader reads the title and the line together.
    return MergeSemantics(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: muted),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.titleMedium?.copyWith(color: muted),
                    ),
                    Text(text, style: theme.bodyMedium?.copyWith(color: muted)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
