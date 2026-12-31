import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/app_services.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../../theme.dart';
import '../../widgets/app_buttons.dart';
import '../auth/auth_fields.dart';
import 'staff_code.dart';
import 'staff_labels.dart';
import 'staff_repository.dart';

/// One worker in S-13, with "remove" or "restore".
class StaffCard extends StatefulWidget {
  const StaffCard({super.key, required this.member});

  final StaffMember member;

  @override
  State<StaffCard> createState() => _StaffCardState();
}

class _StaffCardState extends State<StaffCard> {
  /// Until the server answers, the card says "waiting" and keeps the old
  /// status: a removal must not look finished before it is (SF-21).
  bool _busy = false;
  StaffFailure? _failure;

  Future<bool> _confirmRemoval(AppLocalizations l10n) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
          title: Text(l10n.staffRemoveTitle(bidiIsolate(widget.member.title))),
          content: Text(l10n.staffRemoveText),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.staffRemove),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _setActive(bool active) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final staff = AppServices.of(context).staff!;
    if (!active && !await _confirmRemoval(l10n)) return;
    if (!mounted) return;
    setState(() {
      _busy = true;
      _failure = null;
    });
    try {
      await staff.setActive(widget.member.uid, active: active);
      final name = bidiIsolate(widget.member.title);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              active
                  ? l10n.staffRestoredDone(name)
                  : l10n.staffRemovedDone(name),
            ),
          ),
        );
    } on StaffException catch (e) {
      if (mounted) setState(() => _failure = e.failure);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final muted = text.bodyLarge?.copyWith(color: context.appColors.mutedText);
    final member = widget.member;
    final addedAt = member.addedAt;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                Text(bidiIsolate(member.title), style: text.titleMedium),
                _StatusPill(active: member.active),
              ],
            ),
            if (member.code case final code?) ...[
              const SizedBox(height: 8),
              Text(
                '${l10n.staffCodeLabel} ${bidiIsolate(formatStaffCode(code))}',
                style: text.bodyLarge,
              ),
            ],
            if (addedAt != null) ...[
              const SizedBox(height: 4),
              Text(
                l10n.staffAddedOn(
                  (DateFormat.yMMMd(
                    l10n.localeName,
                  )..useNativeDigits = false).format(addedAt),
                ),
                style: muted,
              ),
            ],
            if (_failure case final failure?) ...[
              const SizedBox(height: 12),
              AuthErrorBanner(failure.message(l10n)),
            ],
            const SizedBox(height: 12),
            if (_busy) ...[
              Semantics(
                liveRegion: true,
                child: Text(l10n.staffWaiting, style: muted),
              ),
              const SizedBox(height: 8),
            ],
            SecondaryButton(
              icon: member.active
                  ? Icons.person_off_outlined
                  : Icons.person_add_alt_outlined,
              label: member.active ? l10n.staffRemove : l10n.staffRestore,
              isLoading: _busy,
              onPressed: () => _setActive(!member.active),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = active
        ? context.appColors.statusFixed
        : context.appColors.statusPlanned;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: ShapeDecoration(
        color: colors.background,
        shape: StadiumBorder(side: BorderSide(color: colors.accent)),
      ),
      child: Text(
        active ? l10n.staffActive : l10n.staffRemoved,
        style: Theme.of(context).textTheme.labelLarge
            ?.copyWith(color: colors.foreground, fontWeight: FontWeight.w700),
      ),
    );
  }
}
