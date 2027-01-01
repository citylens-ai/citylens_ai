import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../auth/auth_controller.dart';
import '../../data/app_services.dart';
import '../../l10n/app_localizations.dart';
import '../../media/photo_processor.dart';
import '../../models/issue.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/notice_box.dart';
import '../close_task/issue_photos.dart' show PhotoImage;
import '../ops_room/issue_update.dart' show issueUpdateTimeout;
import '../report/report_photo.dart' show CameraAccessDeniedException;
import 'problem_labels.dart';
import 'task_problem.dart';

/// "Can't be done now" on S-5 (SF-8, FR-22, FR-47): the reason, a short text
/// for "other", and a photo if the worker wants.
Future<void> showReportProblemSheet(BuildContext context, String issueId) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => _ReportProblemSheet(
        issueId: issueId,
        messenger: ScaffoldMessenger.of(context),
      ),
    );

class _ReportProblemSheet extends StatefulWidget {
  const _ReportProblemSheet({required this.issueId, required this.messenger});

  final String issueId;

  /// Of the screen below: a message must stay after the sheet closes.
  final ScaffoldMessengerState messenger;

  @override
  State<_ReportProblemSheet> createState() => _ReportProblemSheetState();
}

class _ReportProblemSheetState extends State<_ReportProblemSheet> {
  final _text = TextEditingController();
  ProblemReason? _reason;

  /// Already blurred (FR-23).
  Uint8List? _photo;
  bool _takingPhoto = false;
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  bool get _canSend =>
      _reason != null &&
      !_takingPhoto &&
      (_reason != ProblemReason.other || _text.text.trim().isNotEmpty);

  Future<void> _takePhoto() async {
    if (_takingPhoto) return;
    final l10n = AppLocalizations.of(context);
    final services = AppServices.of(context);
    setState(() {
      _takingPhoto = true;
      _error = null;
    });
    Uint8List? photo;
    String? error;
    try {
      final path = await services.takeReportPhoto();
      // Blurs it, and deletes the original also when it fails.
      if (path != null) photo = await services.photoProcessor.process(path);
    } on CameraAccessDeniedException {
      error = l10n.cameraPermissionDenied;
    } on PhotoProcessingException {
      error = l10n.photoProcessingFailed;
    } catch (e) {
      debugPrint('Problem photo failed: $e');
      error = l10n.cameraFailed;
    }
    if (!mounted) return;
    setState(() {
      _takingPhoto = false;
      _photo = photo ?? _photo;
      _error = error;
    });
  }

  Future<void> _send() async {
    final reason = _reason;
    final user = AuthScope.read(context).user;
    if (reason == null || user == null || _sending || !_canSend) return;
    final l10n = AppLocalizations.of(context);
    final services = AppServices.of(context);
    setState(() {
      _sending = true;
      _error = null;
    });
    final sending = services.problems!.report(
      issueId: widget.issueId,
      userId: user.uid,
      reason: reason,
      text: reason == ProblemReason.other ? _text.text.trim() : null,
      jpeg: _photo,
    );
    try {
      await sending.timeout(issueUpdateTimeout);
      _close(l10n.problemSent);
    } on TimeoutException {
      // Saved on the phone, like closing a task. If the server refuses it
      // later, Firestore takes it back and the task is in the route again.
      unawaited(
        sending.catchError((Object e) => debugPrint('Late problem: $e')),
      );
      _close(l10n.updateWaiting);
    } catch (e) {
      debugPrint('Problem was not saved: $e');
      final error = await _whyRefused(services, l10n);
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = error;
      });
    }
  }

  /// A refusal is never shown as a success; this only finds the right words.
  Future<String> _whyRefused(
    AppServices services,
    AppLocalizations l10n,
  ) async {
    try {
      final issue = await services.issues
          .getIssue(widget.issueId)
          .timeout(issueUpdateTimeout);
      if (issue == null || issue.status == IssueStatus.fixed) {
        return l10n.issueClosedMeanwhile;
      }
      final problem = await services.problems!
          .getProblem(widget.issueId)
          .timeout(issueUpdateTimeout);
      if (problem?.keepsOutOfRoute(DateTime.now()) ?? false) {
        return l10n.problemAlreadyReported;
      }
    } catch (e) {
      debugPrint('Problem not read after a refusal: $e');
    }
    return l10n.urgentFailed;
  }

  void _close(String message) {
    widget.messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
    // Only this sheet: the worker may have closed it while it was saving.
    if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      // Above the keyboard.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                header: true,
                child: Text(l10n.problemTitle, style: textTheme.titleLarge),
              ),
              const SizedBox(height: 4),
              Text(l10n.problemHint, style: textTheme.bodyLarge),
              const SizedBox(height: 8),
              IgnorePointer(
                ignoring: _sending,
                child: RadioGroup<ProblemReason>(
                  groupValue: _reason,
                  onChanged: (reason) => setState(() => _reason = reason),
                  child: Column(
                    children: [
                      for (final reason in ProblemReason.values)
                        RadioListTile<ProblemReason>(
                          contentPadding: EdgeInsets.zero,
                          value: reason,
                          title: Text(
                            reason.label(l10n),
                            style: textTheme.bodyLarge,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (_reason == ProblemReason.other) ...[
                const SizedBox(height: 8),
                TextField(
                  controller: _text,
                  enabled: !_sending,
                  maxLength: TaskProblem.maxTextLength,
                  minLines: 1,
                  maxLines: 3,
                  decoration: InputDecoration(labelText: l10n.problemText),
                  onChanged: (_) => setState(() {}),
                ),
              ],
              const SizedBox(height: 12),
              if (_photo case final photo?) ...[
                PhotoImage(jpeg: photo, label: l10n.problemPhoto, height: 160),
                const SizedBox(height: 12),
              ],
              SecondaryButton(
                label: _photo == null
                    ? l10n.problemAddPhoto
                    : l10n.retakeAfterPhoto,
                icon: Icons.photo_camera_outlined,
                isLoading: _takingPhoto,
                onPressed: _sending ? null : _takePhoto,
              ),
              if (_error case final error?) ...[
                const SizedBox(height: 12),
                Semantics(
                  liveRegion: true,
                  child: NoticeBox(text: error, needsAttention: true),
                ),
              ],
              const SizedBox(height: 12),
              PrimaryButton(
                label: l10n.problemSend,
                icon: Icons.send,
                isLoading: _sending,
                onPressed: _canSend ? _send : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
