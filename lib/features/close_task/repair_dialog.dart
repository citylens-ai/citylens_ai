import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../data/app_services.dart';
import '../../l10n/app_localizations.dart';
import '../../models/issue.dart';
import '../../models/photo.dart';
import 'repair_check.dart';

/// The closing goes on, with the answer of the AI if there is one.
typedef RepairDecision = ({RepairCheck? check});

/// Before a task is closed (SF-24, FR-36): the AI compares the photos. Without
/// an answer, or when it says "fixed", the closing goes on by itself. Otherwise
/// the crew decides. Null: back to the task, nothing is closed.
Future<RepairDecision?> confirmRepair(
  BuildContext context, {
  required Issue issue,
  required Future<Photo?>? original,
  required Uint8List after,
}) async {
  final checker = AppServices.of(context).repairChecker;
  if (checker == null || original == null || issue.photoId == null) {
    return (check: null);
  }
  final answer = checker.check(
    issue: issue,
    original: original.then((photo) => photo?.jpeg),
    after: after,
  );
  return showDialog<RepairDecision>(
    context: context,
    // A tap next to it must not look like a decision.
    barrierDismissible: false,
    builder: (context) => _RepairDialog(answer: answer),
  );
}

String closeReasonText(AppLocalizations l10n, CloseReason reason) =>
    switch (reason) {
      CloseReason.notVisible => l10n.repairReasonNotVisible,
      CloseReason.temporary => l10n.repairReasonTemporary,
      CloseReason.wrongOriginal => l10n.repairReasonOriginal,
      CloseReason.other => l10n.repairReasonOther,
      CloseReason.newPhotoUnchecked => l10n.repairNewPhotoUnchecked,
    };

class _RepairDialog extends StatefulWidget {
  const _RepairDialog({required this.answer});

  final Future<RepairCheck?> answer;

  @override
  State<_RepairDialog> createState() => _RepairDialogState();
}

class _RepairDialogState extends State<_RepairDialog> {
  /// Null while the AI looks at the photos.
  RepairCheck? _check;
  CloseReason? _reason;

  @override
  void initState() {
    super.initState();
    _wait();
  }

  Future<void> _wait() async {
    final check = await widget.answer;
    if (!mounted) return;
    // With a reason it is the warning about an earlier photo: no question.
    if (check == null ||
        check.result == RepairResult.fixed ||
        check.reason != null) {
      Navigator.pop<RepairDecision>(context, (check: check));
    } else {
      setState(() => _check = check);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final check = _check;
    if (check == null) {
      return AlertDialog(
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            const CircularProgressIndicator(),
            Text(
              l10n.repairChecking,
              style: text.titleMedium,
              textAlign: TextAlign.center,
            ),
            Text(
              l10n.repairCheckingHint,
              style: text.bodyLarge,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }
    final reason = _reason;
    return AlertDialog(
      scrollable: true,
      title: Text(
        check.result == RepairResult.notFixed
            ? l10n.repairNotFixedTitle
            : l10n.repairUnsureTitle,
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.repairWarningText, style: text.bodyLarge),
          const SizedBox(height: 8),
          RadioGroup<CloseReason>(
            groupValue: reason,
            onChanged: (value) => setState(() => _reason = value),
            child: Column(
              children: [
                for (final choice in CloseReason.choices)
                  RadioListTile<CloseReason>(
                    value: choice,
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      closeReasonText(l10n, choice),
                      style: text.bodyLarge,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: reason == null
              ? null
              : () => Navigator.pop<RepairDecision>(context, (
                  check: check.because(reason),
                )),
          child: Text(l10n.repairCloseAnyway),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.repairBack),
        ),
      ],
    );
  }
}
