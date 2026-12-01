import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../l10n/labels.dart';
import '../models/issue.dart';

/// Small colored chip that shows an issue status: received / planned / fixed.
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status});

  final IssueStatus status;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);

    final (background, foreground) = switch (status) {
      IssueStatus.received => (
        colors.secondaryContainer,
        colors.onSecondaryContainer,
      ),
      IssueStatus.planned => (
        colors.tertiaryContainer,
        colors.onTertiaryContainer,
      ),
      IssueStatus.fixed => (colors.primaryContainer, colors.onPrimaryContainer),
    };

    return Chip(
      label: Text(status.label(l10n)),
      backgroundColor: background,
      labelStyle: Theme.of(
        context,
      ).textTheme.labelLarge?.copyWith(color: foreground),
      side: BorderSide.none,
    );
  }
}
