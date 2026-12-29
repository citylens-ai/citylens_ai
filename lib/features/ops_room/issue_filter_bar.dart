import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import 'issue_filter.dart';
import '../../models/issue.dart';
import '../../theme.dart';
import 'sideways_row.dart';

/// The three filter chips of the live map: type, severity, status (FR-24).
/// Each chip shows its current value and opens a list of choices.
///
/// One row that scrolls sideways. "Clear" stays outside the scrolling part,
/// so it is always visible while a filter is on.
class IssueFilterBar extends StatelessWidget {
  const IssueFilterBar({
    super.key,
    required this.filter,
    required this.onChanged,
    this.showClear = true,
  });

  final IssueFilter filter;
  final ValueChanged<IssueFilter> onChanged;

  /// Whether a changed filter adds the "clear" button.
  final bool showClear;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;
    final type = filter.type;

    final chips = SidewaysRow(
      children: [
        _FilterChip<IssueType?>(
          icon: Icons.category_outlined,
          label: l10n.filterChipLabel(
            l10n.typeLabel,
            type == null ? l10n.filterAll : type.label(l10n),
          ),
          title: l10n.typeLabel,
          isActive: type != null,
          selected: type,
          options: [
            (null, l10n.filterAll),
            for (final t in IssueType.values) (t, t.label(l10n)),
          ],
          onSelected: (t) => onChanged(filter.copyWith(type: () => t)),
        ),
        _FilterChip<int>(
          icon: Icons.warning_amber,
          label: l10n.filterChipLabel(
            l10n.severityLabel,
            severityText(l10n, filter.minSeverity),
          ),
          title: l10n.severityLabel,
          isActive: filter.minSeverity != IssueFilter.initial.minSeverity,
          selected: filter.minSeverity,
          options: [
            for (var level = 1; level <= 5; level++)
              (level, severityText(l10n, level)),
          ],
          onSelected: (level) => onChanged(filter.copyWith(minSeverity: level)),
        ),
        _FilterChip<StatusFilter>(
          icon: Icons.flag_outlined,
          label: l10n.filterChipLabel(
            l10n.statusLabel,
            statusText(l10n, filter.status),
          ),
          title: l10n.statusLabel,
          isActive: filter.status != IssueFilter.initial.status,
          selected: filter.status,
          options: [
            for (final s in StatusFilter.values) (s, statusText(l10n, s)),
          ],
          onSelected: (s) => onChanged(filter.copyWith(status: s)),
        ),
      ],
    );
    return Row(
      children: [
        // Always at the same place in the tree, so the row keeps its scroll
        // position when "clear" appears.
        Expanded(child: chips),
        if (showClear && !filter.isInitial) ...[
          const SizedBox(width: 8),
          IconButton(
            tooltip: l10n.clearFilter,
            style: IconButton.styleFrom(
              minimumSize: const Size(48, 48),
              backgroundColor: colors.urgentBadge,
              foregroundColor: colors.onUrgentBadge,
              side: BorderSide(color: colors.urgentAccent),
            ),
            icon: const Icon(Icons.filter_alt_off),
            onPressed: () => onChanged(IssueFilter.initial),
          ),
        ],
      ],
    );
  }

  static String severityText(AppLocalizations l10n, int minSeverity) =>
      switch (minSeverity) {
        1 => l10n.filterAll,
        5 => l10n.severityValue(5),
        _ => l10n.severityAtLeast(minSeverity),
      };

  static String statusText(AppLocalizations l10n, StatusFilter status) =>
      switch (status) {
        StatusFilter.open => l10n.statusOpen,
        StatusFilter.received => IssueStatus.received.label(l10n),
        StatusFilter.planned => IssueStatus.planned.label(l10n),
        StatusFilter.fixed => IssueStatus.fixed.label(l10n),
        StatusFilter.all => l10n.filterAll,
      };
}

/// A chip that opens a bottom sheet with one choice per line.
class _FilterChip<T> extends StatelessWidget {
  const _FilterChip({
    required this.icon,
    required this.label,
    required this.title,
    required this.isActive,
    required this.selected,
    required this.options,
    required this.onSelected,
  });

  final IconData icon;
  final String label;
  final String title;

  /// Changed from the default: the chip has the calm color.
  final bool isActive;
  final T selected;
  final List<(T, String)> options;
  final ValueChanged<T> onSelected;

  Future<void> _choose(BuildContext context) async {
    // A record wraps the value, so "all" (null) is a real choice and
    // closing the sheet without a choice returns null.
    final choice = await showModalBottomSheet<(T,)>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(title, style: Theme.of(context).textTheme.titleLarge),
            ),
            for (final (value, text) in options)
              ListTile(
                title: Text(text),
                trailing: value == selected ? const Icon(Icons.check) : null,
                selected: value == selected,
                onTap: () => Navigator.pop(context, (value,)),
              ),
          ],
        ),
      ),
    );
    if (choice == null) return;
    onSelected(choice.$1);
    // The row got narrower ("clear") or the chip wider: after they are laid
    // out, bring the changed chip to the middle of the row.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted) return;
      final chip = context.findRenderObject();
      if (chip == null) return;
      Scrollable.of(context).position.ensureVisible(
        chip,
        alignment: 0.5,
        duration: const Duration(milliseconds: 200),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return ActionChip(
      backgroundColor: isActive ? colors.calmTint : null,
      side: isActive ? BorderSide(color: colors.calmAccent) : null,
      avatar: Icon(icon),
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: Text(label)),
          const Icon(Icons.arrow_drop_down),
        ],
      ),
      onPressed: () => _choose(context),
    );
  }
}
