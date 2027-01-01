import 'package:material_ui/material_ui.dart';

import '../../data/app_services.dart';
import '../../l10n/app_localizations.dart';
import '../../theme.dart';
import 'repair_check.dart';
import 'repair_dialog.dart' show closeReasonText;

/// What the AI said when this task was closed, and why it was closed anyway
/// (SF-24, FR-36). For crew and manager, in S-5 and S-8. Never for residents.
class RepairCheckCard extends StatefulWidget {
  const RepairCheckCard({super.key, required this.issueId});

  final String issueId;

  @override
  State<RepairCheckCard> createState() => _RepairCheckCardState();
}

class _RepairCheckCardState extends State<RepairCheckCard> {
  Future<RepairCheck?>? _check;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _check ??= AppServices.of(context).issues.getRepairCheck(widget.issueId);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return FutureBuilder(
      future: _check,
      builder: (context, snapshot) {
        final done = snapshot.connectionState == ConnectionState.done;
        final check = snapshot.data;
        return Card(
          child: ListTile(
            leading: Icon(
              check?.result == RepairResult.fixed
                  ? Icons.verified_outlined
                  : Icons.help_outline,
              color: context.appColors.primaryInk,
            ),
            title: Text(
              l10n.repairCheckTitle,
              style: theme.textTheme.titleMedium,
            ),
            subtitle: Text(
              !done
                  ? '…'
                  : snapshot.hasError
                  ? l10n.repairLoadError
                  : check == null
                  ? l10n.repairNotVerified
                  : _text(l10n, check),
              style: theme.textTheme.bodyLarge,
            ),
          ),
        );
      },
    );
  }

  static String _text(AppLocalizations l10n, RepairCheck check) {
    final result = switch (check.result) {
      RepairResult.fixed => l10n.repairResultFixed,
      RepairResult.notFixed => l10n.repairResultNotFixed,
      RepairResult.unsure => l10n.repairResultUnsure,
    };
    return [
      // "Not sure (40%)" would say nothing.
      if (check.confidence case final confidence?
          when check.result != RepairResult.unsure)
        l10n.repairConfidence(result, (confidence * 100).round())
      else
        result,
      if (check.reason == CloseReason.newPhotoUnchecked)
        l10n.repairNewPhotoUnchecked
      else if (check.reason case final reason?)
        l10n.repairClosedBecause(closeReasonText(l10n, reason)),
    ].join('\n');
  }
}
