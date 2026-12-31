import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../theme.dart';

/// Five buttons, severity 1 to 5, for S-6 when the AI gave no severity
/// (SF-2, US-1). With an AI severity the screen shows SeverityLabel instead.
/// A worker also corrects the severity of a drive finding with it (FR-18).
class SeverityPicker extends StatelessWidget {
  const SeverityPicker({
    super.key,
    required this.severity,
    required this.onChanged,
    this.title,
  });

  /// Null: "Severity (optional)", for S-6.
  final String? title;

  /// What is sent now: the default until the resident chooses.
  final int severity;

  /// Null while the report is being sent.
  final ValueChanged<int>? onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context).textTheme;
    final muted = theme.bodyMedium?.copyWith(
      color: context.appColors.mutedText,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title ?? l10n.severityOptional, style: theme.titleSmall),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) => Row(
            // On a very narrow phone the gaps shrink, not the buttons (48 px).
            spacing: constraints.maxWidth < 272 ? 4 : 8,
            children: [
              for (var level = 1; level <= 5; level++)
                Expanded(
                  child: _LevelButton(
                    level: level,
                    selected: level == severity,
                    onTap: onChanged == null ? null : () => onChanged!(level),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        // The meaning of the two ends, each under its button. The buttons say
        // it too, so a screen reader does not read it twice.
        ExcludeSemantics(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 16,
            children: [
              Expanded(child: Text(l10n.severityLowest, style: muted)),
              Expanded(
                child: Text(
                  l10n.severityHighest,
                  style: muted,
                  textAlign: TextAlign.end,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LevelButton extends StatelessWidget {
  const _LevelButton({
    required this.level,
    required this.selected,
    required this.onTap,
  });

  final int level;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;
    final color = selected ? colors.severityColor(level) : colors.canvas;
    // "Severity 5, Immediate danger", and whether it is the chosen one.
    final label = [
      l10n.severityValue(level),
      if (level == 1) l10n.severityLowest,
      if (level == 5) l10n.severityHighest,
    ].join(', ');
    return Semantics(
      container: true,
      button: true,
      enabled: onTap != null,
      inMutuallyExclusiveGroup: true,
      checked: selected,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: color,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: selected ? color : colors.cardBorder),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Center(
              child: Text(
                '$level',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: selected
                      ? colors.onSeverityColor(level)
                      : colors.primaryInk,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
