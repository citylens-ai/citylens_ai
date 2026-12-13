import 'dart:async';
import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../auth/auth_controller.dart';
import '../data/app_services.dart';
import '../l10n/app_localizations.dart';
import '../l10n/labels.dart';
import '../logic/priority_breakdown.dart';
import '../media/photo_processor.dart';
import '../models/issue.dart';
import '../models/photo.dart';
import '../theme.dart';
import '../widgets/gradient_app_bar.dart';
import '../widgets/issue_location_map.dart';
import '../widgets/issue_type_icon.dart';
import '../widgets/language_menu_button.dart';
import '../widgets/navigate_button.dart';
import '../widgets/priority_line.dart';
import '../widgets/severity_label.dart';

/// S-5: details of one task, and closing it (SF-5, FR-20, FR-21).
///
/// Receives the issue id (a String) as route `arguments` and follows the
/// issue live from Firestore, so a change by someone else shows at once.
class TaskDetailsScreen extends StatefulWidget {
  const TaskDetailsScreen({super.key});

  /// How long we wait for the server after "Close task". Without a
  /// connection Firestore keeps the close on the phone and sends it later,
  /// so after this time the task is shown as "waiting to send".
  static const sendTimeout = Duration(seconds: 5);

  @override
  State<TaskDetailsScreen> createState() => _TaskDetailsScreenState();
}

class _TaskDetailsScreenState extends State<TaskDetailsScreen> {
  String? _issueId;
  Stream<Issue?>? _issue;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Created once: a new stream on every build would restart the listener.
    if (_issue == null) {
      final args = ModalRoute.of(context)?.settings.arguments;
      _issueId = args is String ? args : null;
      final id = _issueId;
      _issue = id == null
          ? Stream.value(null)
          : AppServices.of(context).issues.watchIssue(id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return StreamBuilder<Issue?>(
      stream: _issue,
      builder: (context, snapshot) {
        final Widget body;
        if (snapshot.hasError) {
          body = _CenteredText(l10n.taskLoadError);
        } else if (snapshot.connectionState == ConnectionState.waiting) {
          body = const Center(child: CircularProgressIndicator());
        } else if (snapshot.data case final issue?) {
          body = _TaskDetails(issue: issue);
        } else {
          body = _CenteredText(l10n.taskNotFound);
        }
        return Scaffold(
          appBar: GradientAppBar(
            title: Text(l10n.taskDetailsTitle),
            actions: const [LanguageMenuButton()],
          ),
          body: body,
        );
      },
    );
  }
}

/// The details of a loaded issue, the "after" photo and the close button.
class _TaskDetails extends StatefulWidget {
  const _TaskDetails({required this.issue});

  final Issue issue;

  @override
  State<_TaskDetails> createState() => _TaskDetailsState();
}

class _TaskDetailsState extends State<_TaskDetails> {
  /// The photo of the first report; null while there is no photo id.
  Future<Photo?>? _original;
  String? _originalId;

  /// The "after" photo, once taken (JPEG bytes ready to save).
  Uint8List? _after;
  bool _closing = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadOriginal();
  }

  @override
  void didUpdateWidget(_TaskDetails oldWidget) {
    super.didUpdateWidget(oldWidget);
    _loadOriginal();
  }

  /// Reads the original photo once (again only if the issue's photo changes).
  void _loadOriginal() {
    final id = widget.issue.photoId;
    if (id == _originalId && (_original != null || id == null)) return;
    _originalId = id;
    _original = id == null ? null : AppServices.of(context).issues.getPhoto(id);
  }

  Future<void> _takeAfterPhoto() async {
    final l10n = AppLocalizations.of(context);
    final services = AppServices.of(context);
    Uint8List? original;
    try {
      original = (await _original)?.jpeg;
    } catch (_) {
      // No original photo (offline): the camera still opens (US-21).
    }
    if (!mounted) return;
    try {
      final jpeg = await services.takeAfterPhoto(context, original: original);
      if (jpeg != null && mounted) setState(() => _after = jpeg);
    } on PhotoProcessingException catch (e) {
      // Nothing was saved; the user takes the photo again (FR-23).
      debugPrint('After photo processing failed: $e');
      if (mounted) _showMessage(l10n.photoProcessingFailed);
    } catch (_) {
      if (mounted) _showMessage(l10n.cameraFailed);
    }
  }

  Future<void> _close() async {
    final after = _after;
    final user = AuthScope.of(context).user;
    if (after == null || user == null || _closing) return;
    final l10n = AppLocalizations.of(context);
    final issues = AppServices.of(context).issues;
    // Read before the await: after it the screen may be gone.
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    setState(() => _closing = true);
    final close = issues.closeIssue(
      issueId: widget.issue.id,
      closedBy: user.uid,
      afterPhotoId: issues.newPhotoId(),
      jpeg: after,
    );
    bool sent;
    try {
      await close.timeout(TaskDetailsScreen.sendTimeout);
      sent = true;
    } on TimeoutException {
      // Offline: Firestore already saved the close on the phone and sends it
      // when the connection is back (US-7). Errors after this are logged.
      sent = false;
      unawaited(
        close.catchError(
          (Object e) => debugPrint('Close of ${widget.issue.id} failed: $e'),
        ),
      );
    } catch (e) {
      debugPrint('Close of ${widget.issue.id} failed: $e');
      if (!mounted) return;
      setState(() => _closing = false);
      _showMessage(l10n.closeFailed);
      return;
    }
    messenger.showSnackBar(
      SnackBar(
        content: Text(sent ? l10n.taskClosedSent : l10n.taskClosedPending),
      ),
    );
    if (navigator.canPop()) navigator.pop();
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final issue = widget.issue;
    final languageCode = Localizations.localeOf(context).languageCode;
    final isOpen = issue.status != IssueStatus.fixed;

    final list = ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _IssueHeaderCard(issue: issue, languageCode: languageCode),
        if (!isOpen) ...[const SizedBox(height: 12), _ClosedCard(issue: issue)],
        const SizedBox(height: 12),
        _SectionCard(
          title: l10n.originalPhoto,
          child: _OriginalPhoto(photo: _original),
        ),
        if (isOpen) ...[
          const SizedBox(height: 12),
          _SectionCard(
            title: l10n.afterPhoto,
            child: _AfterPhoto(
              jpeg: _after,
              onTake: _closing ? null : _takeAfterPhoto,
            ),
          ),
        ],
        const SizedBox(height: 12),
        _SectionCard(
          title: l10n.map,
          child: IssueLocationMap(lat: issue.lat, lng: issue.lng),
        ),
        if (isOpen) ...[
          const SizedBox(height: 8),
          // FR-14 (SF-4): Waze or Google Maps to the task.
          NavigateButton(lat: issue.lat, lng: issue.lng),
        ],
      ],
    );

    if (!isOpen) return list;

    // The main action stays visible at the bottom.
    return Column(
      children: [
        Expanded(child: list),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ElevatedButton.icon(
                  // Disabled until the "after" photo is taken (FR-21).
                  onPressed: _after == null || _closing ? null : _close,
                  icon: _closing
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.task_alt),
                  label: Text(l10n.closeTask),
                ),
                if (_after == null) ...[
                  const SizedBox(height: 6),
                  Text(
                    l10n.closeNeedsAfterPhoto,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// The original photo: loading, the image, "no photo" or an error.
class _OriginalPhoto extends StatelessWidget {
  const _OriginalPhoto({required this.photo});

  final Future<Photo?>? photo;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final photo = this.photo;
    if (photo == null) return _PhotoNote(l10n.noOriginalPhoto);
    return FutureBuilder<Photo?>(
      future: photo,
      builder: (context, snapshot) {
        if (snapshot.hasError) return _PhotoNote(l10n.originalPhotoLoadError);
        if (snapshot.connectionState != ConnectionState.done) {
          return const SizedBox(
            height: 200,
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final jpeg = snapshot.data?.jpeg;
        if (jpeg == null) return _PhotoNote(l10n.noOriginalPhoto);
        return _PhotoImage(jpeg: jpeg, label: l10n.originalPhoto);
      },
    );
  }
}

/// The "after" photo once taken, or the button that opens the camera.
class _AfterPhoto extends StatelessWidget {
  const _AfterPhoto({required this.jpeg, required this.onTake});

  final Uint8List? jpeg;
  final VoidCallback? onTake;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final jpeg = this.jpeg;
    if (jpeg == null) {
      return OutlinedButton.icon(
        onPressed: onTake,
        icon: const Icon(Icons.photo_camera),
        label: Text(l10n.takeAfterPhoto),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _PhotoImage(jpeg: jpeg, label: l10n.afterPhoto),
        const SizedBox(height: 8),
        TextButton.icon(
          onPressed: onTake,
          icon: const Icon(Icons.refresh),
          label: Text(l10n.retakeAfterPhoto),
        ),
      ],
    );
  }
}

class _PhotoImage extends StatelessWidget {
  const _PhotoImage({required this.jpeg, required this.label});

  final Uint8List jpeg;
  final String label;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.memory(
        jpeg,
        height: 220,
        width: double.infinity,
        fit: BoxFit.cover,
        semanticLabel: label,
        // Bytes that are not a valid image show a note, not a crash.
        errorBuilder: (context, error, stack) =>
            _PhotoNote(AppLocalizations.of(context).originalPhotoLoadError),
      ),
    );
  }
}

class _PhotoNote extends StatelessWidget {
  const _PhotoNote(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(
          Icons.image_not_supported_outlined,
          color: theme.colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: theme.textTheme.bodyLarge)),
      ],
    );
  }
}

/// A card with a small title above its content.
class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            child,
          ],
        ),
      ),
    );
  }
}

/// Shown when the issue is already fixed.
class _ClosedCard extends StatelessWidget {
  const _ClosedCard({required this.issue});

  final Issue issue;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final closedAt = issue.closedAt;
    final locale = Localizations.localeOf(context).toLanguageTag();
    return Card(
      color: context.appColors.tealTint,
      child: ListTile(
        leading: Icon(Icons.task_alt, color: context.appColors.onTealTint),
        title: Text(l10n.taskAlreadyClosed, style: theme.textTheme.titleMedium),
        subtitle: closedAt == null
            ? null
            : Text(l10n.closedOn(DateFormat.yMd(locale).format(closedAt))),
      ),
    );
  }
}

class _CenteredText extends StatelessWidget {
  const _CenteredText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
      ),
    );
  }
}

/// Type, severity pill, reporters, opening date, place and AI description.
class _IssueHeaderCard extends StatelessWidget {
  const _IssueHeaderCard({required this.issue, required this.languageCode});

  final Issue issue;
  final String languageCode;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final appColors = context.appColors;
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final locale = Localizations.localeOf(context).toLanguageTag();

    Widget info(IconData icon, String text) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 20, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 4),
        Flexible(child: Text(text, style: muted)),
      ],
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: appColors.tealTint,
                  foregroundColor: appColors.onTealTint,
                  child: Icon(issue.type.icon),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        issue.type.label(l10n),
                        style: theme.textTheme.titleLarge,
                      ),
                      const SizedBox(height: 4),
                      SeverityLabel(severity: issue.severity),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 16,
              runSpacing: 6,
              children: [
                info(
                  Icons.people_outline,
                  l10n.reportersCount(issue.reportersCount),
                ),
                info(
                  Icons.event_outlined,
                  l10n.openedOn(DateFormat.yMd(locale).format(issue.createdAt)),
                ),
                info(Icons.schedule, l10n.openedDaysAgo(issue.waitingDays)),
              ],
            ),
            // FR-41 (SF-3): why this task has its priority. Open tasks only.
            if (issue.status != IssueStatus.fixed) ...[
              const SizedBox(height: 8),
              PriorityLine(priority: priorityBreakdown(issue, DateTime.now())),
            ],
            const Divider(height: 24),
            // place is optional (display only); real issues may not have it.
            if (issue.place case final place?) ...[
              info(Icons.location_on_outlined, place),
              const SizedBox(height: 8),
            ],
            Text(
              issue.descriptionFor(languageCode),
              style: theme.textTheme.bodyLarge,
            ),
          ],
        ),
      ),
    );
  }
}
