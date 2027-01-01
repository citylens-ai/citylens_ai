import 'package:material_ui/material_ui.dart';

import '../../auth/auth_controller.dart';
import '../../data/app_services.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../../models/issue.dart';
import '../../theme.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/issue_type_icon.dart';
import '../../widgets/severity_label.dart';
import '../ops_room/recent_days.dart';
import '../report/status_chip.dart';
import 'before_after.dart';
import 'seen_repository.dart';
import 'village_map_data.dart';

/// The card of an issue on the village map (S-9): type, severity, status,
/// number of reporters and days (FR-33), "I see it too" (FR-34), or the photos
/// before and after when it was fixed (FR-48).
///
/// It never shows a name, a text or, while the issue is open, a photo (NFR-19).
Future<void> showVillageIssueSheet(
  BuildContext context,
  Issue issue, {
  required VillageMapData data,
}) => showModalBottomSheet<void>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (context) => _VillageIssueSheet(issue: issue, data: data),
);

class _VillageIssueSheet extends StatefulWidget {
  const _VillageIssueSheet({required this.issue, required this.data});

  final Issue issue;
  final VillageMapData data;

  @override
  State<_VillageIssueSheet> createState() => _VillageIssueSheetState();
}

class _VillageIssueSheetState extends State<_VillageIssueSheet> {
  bool _isSaving = false;
  SeenOutcome? _outcome;
  bool _failed = false;

  Future<void> _markSeen() async {
    // A second quick tap can arrive before the button is disabled.
    if (_isSaving) return;
    setState(() {
      _isSaving = true;
      _failed = false;
    });
    SeenOutcome? outcome;
    try {
      outcome = await AppServices.of(context).seen!.markSeen(
        issueId: widget.issue.id,
        userId: AuthScope.read(context).user!.uid,
      );
    } catch (e) {
      // No connection, no answer, or refused by the rules.
      debugPrint('"I see it too" failed: $e');
    }
    if (!mounted) return;
    setState(() {
      _isSaving = false;
      _outcome = outcome;
      _failed = outcome == null;
    });
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.data,
    builder: (context, _) {
      final l10n = AppLocalizations.of(context);
      final theme = Theme.of(context);
      final issue = widget.data.latest(widget.issue);
      final fixedAgo = fixedDaysAgo(issue, DateTime.now());

      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Icon(issue.type.icon, color: theme.colorScheme.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      issue.type.label(l10n),
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  SeverityLabel(severity: issue.severity),
                  StatusChip(status: issue.status, noRepair: issue.noRepair),
                ],
              ),
              const SizedBox(height: 12),
              _Fact(
                icon: Icons.groups_outlined,
                text: l10n.reportersCount(issue.reportersCount),
              ),
              const SizedBox(height: 8),
              // Closed without a repair while this card was open (SF-8): the chip
              // says it, and there is nothing to mark or to compare.
              if (!issue.noRepair)
                _Fact(
                  icon: Icons.schedule,
                  text: fixedAgo == null
                      ? l10n.openedDaysAgo(
                          calendarDaysAgo(issue.createdAt, DateTime.now()),
                        )
                      : l10n.fixedDaysAgo(fixedAgo),
                ),
              const SizedBox(height: 16),
              if (issue.noRepair)
                _Note(icon: Icons.info_outline, text: l10n.seenClosed)
              else if (fixedAgo == null)
                ..._seeItToo(l10n, issue)
              else ...[
                if (_outcome == SeenOutcome.closed) ...[
                  _Note(icon: Icons.info_outline, text: l10n.seenClosed),
                  const SizedBox(height: 12),
                ],
                BeforeAfter(issue: issue),
              ],
            ],
          ),
        ),
      );
    },
  );

  List<Widget> _seeItToo(AppLocalizations l10n, Issue issue) {
    if (AppServices.of(context).seen == null) return const [];
    final isMine = widget.data.isMine(issue.id);
    return switch (_outcome) {
      SeenOutcome.counted => [
        _Note(icon: Icons.check_circle_outline, text: l10n.seenCounted),
      ],
      SeenOutcome.closed => [
        _Note(icon: Icons.info_outline, text: l10n.seenClosed),
      ],
      SeenOutcome.alreadyCounted => [
        _Note(icon: Icons.check, text: l10n.alreadyReported),
      ],
      null when isMine == true => [
        _Note(icon: Icons.check, text: l10n.alreadyReported),
      ],
      null => [
        if (_failed) ...[
          _Note(
            icon: Icons.cloud_off_outlined,
            text: l10n.seenNotConfirmed,
            isError: true,
          ),
          const SizedBox(height: 12),
        ],
        PrimaryButton(
          label: l10n.seeItToo,
          icon: Icons.visibility_outlined,
          isLoading: _isSaving || isMine == null,
          onPressed: _markSeen,
        ),
      ],
    };
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, color: context.appColors.mutedText),
      const SizedBox(width: 8),
      Expanded(child: Text(text, style: Theme.of(context).textTheme.bodyLarge)),
    ],
  );
}

/// What happened after a tap, read aloud by a screen reader.
class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.text, this.isError = false});

  final IconData icon;
  final String text;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final ink = isError ? colors.onUrgentBadge : colors.onCalmTint;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isError ? colors.urgentBadge : colors.calmTint,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Icon(icon, color: ink),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                text,
                style: Theme.of(context).textTheme.bodyLarge
                    ?.copyWith(color: ink),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
