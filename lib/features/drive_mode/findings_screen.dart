import 'dart:async';
import 'dart:math' show max;

import 'package:material_ui/material_ui.dart';

import '../../data/app_services.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../../models/issue.dart';
import '../../widgets/ai_badge.dart';
import '../../widgets/ai_corner_frame.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/demo_snack_bar.dart';
import '../../widgets/language_menu_button.dart';
import '../../widgets/message_card.dart';
import '../../widgets/notice_box.dart';
import '../../widgets/plain_header.dart';
import '../../widgets/severity_label.dart';
import '../report/coordinates_text.dart';
import '../report/issue_matching.dart';
import '../report/location_picker_screen.dart';
import '../report/report_repository.dart';
import 'correct_finding_sheet.dart';
import 'drive_config.dart';
import 'drive_finding.dart';
import 'findings_box.dart';

/// S-4: the worker approves or rejects what the AI found in the drive photos
/// (FR-18, FR-19), one finding after another. The findings wait in the
/// [FindingsBox], so leaving the screen or closing the app loses nothing.
class FindingsScreen extends StatefulWidget {
  const FindingsScreen({super.key});

  @override
  State<FindingsScreen> createState() => _FindingsScreenState();
}

class _FindingsScreenState extends State<FindingsScreen> {
  FindingsBox? _box;
  StreamSubscription<List<Issue>>? _issues;

  /// The open issues, to mark what is already known. Null: not loaded.
  List<Issue>? _open;

  /// The finding on the screen. By id: new findings can arrive before it.
  String? _shown;
  int _index = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_box != null) return;
    final services = AppServices.of(context);
    final box = _box = services.drive!.findings;
    // Not now: it tells its listeners, and this is during a build.
    scheduleMicrotask(box.removeOld);
    // Without them the mark is missing, but approving still merges (FR-9).
    _issues = services.issues.watchOpenIssues().listen(
      (issues) => setState(() => _open = issues),
      onError: (Object e) => debugPrint('Known issues did not load: $e'),
    );
  }

  @override
  void dispose() {
    _issues?.cancel();
    super.dispose();
  }

  void _next(List<DriveFinding> findings) =>
      setState(() => _shown = findings[(_index + 1) % findings.length].id);

  Future<void> _choosePlace(DriveFinding finding) async {
    final point = await LocationPickerScreen.open(
      context,
      initial: finding.point,
    );
    if (point != null) _box!.change(finding.withPoint(point));
  }

  Future<void> _correct(DriveFinding finding) async {
    final corrected = await showCorrectFindingSheet(context, finding);
    if (corrected != null) _box!.change(corrected);
  }

  void _reject(DriveFinding finding) {
    final l10n = AppLocalizations.of(context);
    final box = _box!..reject(finding);
    showDemoSnackBar(
      context,
      l10n.findingRejected,
      action: SnackBarAction(
        label: l10n.undo,
        onPressed: () => box.undoReject(finding),
      ),
    );
  }

  void _deleteWaiting() {
    final l10n = AppLocalizations.of(context);
    final box = _box!;
    final photos = box.removeWaiting();
    showDemoSnackBar(
      context,
      l10n.waitingPhotosDeleted,
      action: SnackBarAction(
        label: l10n.undo,
        onPressed: () => box.restoreWaiting(photos),
      ),
    );
  }

  Future<void> _approve(DriveFinding finding) async {
    final l10n = AppLocalizations.of(context);
    try {
      final result = await _box!.approve(
        finding,
        languageCode: Localizations.localeOf(context).languageCode,
      );
      if (result == null || !mounted) return;
      showDemoSnackBar(context, switch (result.outcome) {
        SubmitOutcome.newIssue => l10n.findingOpenedIssue,
        SubmitOutcome.joined ||
        SubmitOutcome.alreadyReported => l10n.findingJoinedIssue,
        SubmitOutcome.savedOffline => l10n.reportSavedOffline,
      });
    } catch (e) {
      debugPrint('A finding was not saved: $e');
      if (mounted) showDemoSnackBar(context, l10n.findingNotSaved);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final box = _box!;
    return Scaffold(
      body: SafeArea(
        top: false, // the header already handles the status bar
        child: Column(
          children: [
            PlainHeader(
              title: l10n.detectionsReviewTitle,
              leading: const BackButton(),
              actions: const [LanguageMenuButton(iconOnly: true)],
            ),
            Expanded(
              child: ListenableBuilder(
                listenable: box,
                builder: (context, _) => ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  children: _content(l10n, box),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: SizedBox(
                width: double.infinity,
                child: SecondaryButton(
                  // S-3 was replaced by this screen, so this returns to S-2.
                  onPressed: () => Navigator.maybePop(context),
                  label: l10n.finishAndReturn,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _content(AppLocalizations l10n, FindingsBox box) {
    final findings = box.findings;
    final index = findings.indexWhere((f) => f.id == _shown);
    // After approve or reject: the one that took its place.
    _index = index >= 0 ? index : _index.clamp(0, max(0, findings.length - 1));
    // Stays on this one also when an unsure finding arrives before it.
    _shown = findings.isEmpty ? null : findings[_index].id;
    return [
      if (box.waitingCount > 0) ...[
        _Waiting(box: box, onDelete: _deleteWaiting),
        const SizedBox(height: 12),
      ],
      if (box.skippedCount > 0) ...[
        NoticeBox(text: l10n.driveSkipped(box.skippedCount)),
        const SizedBox(height: 12),
      ],
      if (findings.isEmpty)
        MessageCard(
          icon: Icons.fact_check_outlined,
          title: l10n.noFindings,
          text: box.waitingCount > 0 ? null : l10n.noFindingsText,
        )
      else
        _FindingCard(
          key: ValueKey(findings[_index].id),
          finding: findings[_index],
          position: _index + 1,
          total: findings.length,
          isKnown: _isKnown(findings[_index]),
          isSending: box.isSending(findings[_index]),
          onNext: findings.length > 1 ? () => _next(findings) : null,
          onChoosePlace: () => _choosePlace(findings[_index]),
          onCorrect: () => _correct(findings[_index]),
          onApprove: () => _approve(findings[_index]),
          onReject: () => _reject(findings[_index]),
        ),
      if (box.count > 0) ...[
        const SizedBox(height: 12),
        NoticeBox(
          text: box.saveFailed
              ? l10n.findingsNotKept
              : l10n.findingsKept(keepPhotosFor.inDays),
          needsAttention: box.saveFailed,
        ),
      ],
    ];
  }

  /// Whether an approved finding would join an open issue (FR-9).
  bool _isKnown(DriveFinding finding) {
    final point = finding.point;
    return point != null &&
        !finding.needsPlace &&
        matchingIssues(
          _open ?? const [],
          type: finding.type,
          point: point,
        ).isNotEmpty;
  }
}

/// The photos the AI did not check yet.
class _Waiting extends StatelessWidget {
  const _Waiting({required this.box, required this.onDelete});

  final FindingsBox box;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final count = box.waitingCount;
    if (box.isChecking) {
      return NoticeBox(text: l10n.driveChecking(count), isWorking: true);
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Text(
              box.quotaUsedUp ? l10n.driveAiQuota : l10n.driveNoAnswer(count),
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            SecondaryButton(
              label: l10n.checkAgain,
              icon: Icons.refresh,
              onPressed: box.checkAgain,
            ),
            TextButton(
              onPressed: onDelete,
              child: Text(l10n.deleteWaitingPhotos),
            ),
          ],
        ),
      ),
    );
  }
}

class _FindingCard extends StatelessWidget {
  const _FindingCard({
    super.key,
    required this.finding,
    required this.position,
    required this.total,
    required this.isKnown,
    required this.isSending,
    required this.onNext,
    required this.onChoosePlace,
    required this.onCorrect,
    required this.onApprove,
    required this.onReject,
  });

  final DriveFinding finding;
  final int position;
  final int total;
  final bool isKnown;
  final bool isSending;

  /// Null when there is only one finding.
  final VoidCallback? onNext;
  final VoidCallback onChoosePlace;
  final VoidCallback onCorrect;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final suggestion = finding.suggestion;
    final language = Localizations.localeOf(context).languageCode;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            AiBadge(label: l10n.aiDetection),
            Text(
              l10n.detectionCounter(position, total),
              style: text.titleMedium,
            ),
          ],
        ),
        AiCornerFrame(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            // The whole photo, never cut: the issue can be at its edge.
            child: Container(
              color: Colors.black,
              constraints: const BoxConstraints(maxHeight: 320),
              child: Image.memory(
                finding.photo.jpeg,
                fit: BoxFit.contain,
                width: double.infinity,
                semanticLabel: l10n.photoOfReport,
                errorBuilder: (context, _, _) => const SizedBox(height: 160),
              ),
            ),
          ),
        ),
        if (finding.isUnsure)
          NoticeBox(
            icon: Icons.help_outline,
            text: l10n.findingUnsure,
            needsAttention: true,
          ),
        if (isKnown)
          NoticeBox(icon: Icons.link, text: l10n.findingAlreadyKnown),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Text(finding.type.label(l10n), style: text.titleLarge),
                    SeverityLabel(severity: finding.severity),
                  ],
                ),
                Text(
                  suggestion.descriptionFor(language),
                  style: text.bodyLarge,
                ),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  children: [
                    if (finding.isCorrected)
                      Text(l10n.findingCorrected, style: text.titleSmall),
                    TextButton.icon(
                      onPressed: isSending ? null : onCorrect,
                      icon: const Icon(Icons.edit_outlined),
                      label: Text(l10n.correctFinding),
                    ),
                  ],
                ),
                const Divider(),
                _place(context, l10n),
              ],
            ),
          ),
        ),
        Row(
          spacing: 12,
          children: [
            Expanded(
              child: SecondaryButton(
                label: l10n.reject,
                icon: Icons.close,
                onPressed: isSending ? null : onReject,
              ),
            ),
            Expanded(
              child: PrimaryButton(
                label: l10n.approve,
                icon: Icons.check,
                isLoading: isSending,
                onPressed: finding.needsPlace ? null : onApprove,
              ),
            ),
          ],
        ),
        if (onNext case final onNext?)
          TextButton.icon(
            onPressed: onNext,
            icon: const Icon(Icons.navigate_next),
            label: Text(l10n.nextDetection),
          ),
      ],
    );
  }

  Widget _place(BuildContext context, AppLocalizations l10n) {
    if (finding.needsPlace) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          NoticeBox(
            icon: Icons.location_off_outlined,
            text: l10n.findingNeedsPlace,
            needsAttention: true,
          ),
          SecondaryButton(
            label: l10n.pickLocationTitle,
            icon: Icons.map_outlined,
            onPressed: onChoosePlace,
          ),
        ],
      );
    }
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            const Icon(Icons.location_on_outlined),
            Flexible(child: CoordinatesText(finding.point!)),
          ],
        ),
        TextButton(
          onPressed: isSending ? null : onChoosePlace,
          child: Text(l10n.changeLocation),
        ),
      ],
    );
  }
}
