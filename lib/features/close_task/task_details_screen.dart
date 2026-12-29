import 'dart:async';
import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../auth/auth_controller.dart';
import '../../data/app_services.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../../media/photo_processor.dart';
import '../../models/issue.dart';
import '../../models/photo.dart';
import '../../theme.dart';
import '../../widgets/app_buttons.dart';
import 'issue_location_map.dart';
import 'resident_texts.dart';
import '../../widgets/issue_type_icon.dart';
import '../../widgets/language_menu_button.dart';
import '../../widgets/message_card.dart';
import '../../widgets/plain_header.dart';
import '../appearance/appearance_button.dart';
import '../ops_room/urgent_badge.dart';
import 'navigate_button.dart';
import '../priority/priority_line.dart';
import '../../widgets/severity_label.dart';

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
          body = _Problem(icon: Icons.cloud_off, text: l10n.taskLoadError);
        } else if (snapshot.connectionState == ConnectionState.waiting) {
          body = const Center(child: CircularProgressIndicator());
        } else if (snapshot.data case final issue?) {
          body = _TaskDetails(issue: issue);
        } else {
          body = _Problem(icon: Icons.search_off, text: l10n.taskNotFound);
        }
        return Scaffold(
          body: Column(
            children: [
              PlainHeader(
                title: l10n.taskDetailsTitle,
                leading: const BackButton(),
                actions: const [
                  // This screen has no side menu.
                  AppearanceButton(),
                  LanguageMenuButton(iconOnly: true),
                ],
              ),
              Expanded(child: SafeArea(top: false, child: body)),
            ],
          ),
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

  /// What the residents wrote. Read once, when the screen opens.
  Future<List<ResidentText>>? _residentTexts;

  /// The "after" photo, once taken (JPEG bytes ready to save).
  Uint8List? _after;
  bool _closing = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadOriginal();
    _residentTexts ??= AppServices.of(context).issues
        .getResidentTexts(widget.issue.id);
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

    // The order of the cards in the new layout: what the task is, where it is,
    // and at the end closing it. A Column and not a lazy ListView: the cards
    // are few, and the "after" photo must not be dropped while scrolling.
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _IssueHeaderCard(
            issue: issue,
            languageCode: languageCode,
            residentTexts: _residentTexts,
          ),
          if (!isOpen) _ClosedCard(issue: issue),
          _SectionCard(
            title: l10n.originalPhoto,
            children: [
              _OriginalPhoto(photo: _original),
              IssueLocationMap(lat: issue.lat, lng: issue.lng),
              // FR-14 (SF-4): Waze or Google Maps to the task.
              if (isOpen) NavigateButton(lat: issue.lat, lng: issue.lng),
            ],
          ),
          if (isOpen)
            _SectionCard(
              title: l10n.closingTitle,
              children: [
                _AfterPhoto(
                  jpeg: _after,
                  onTake: _closing ? null : _takeAfterPhoto,
                ),
                if (_after == null) _CannotCloseYet(l10n.closeNeedsAfterPhoto),
                PrimaryButton(
                  // Disabled until the "after" photo is taken (FR-21).
                  onPressed: _after == null ? null : _close,
                  isLoading: _closing,
                  icon: Icons.task_alt,
                  label: l10n.closeTask,
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Why the "Close task" button under it is disabled (FR-21).
class _CannotCloseYet extends StatelessWidget {
  const _CannotCloseYet(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.urgentBadge,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.urgentAccent),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, color: colors.onUrgentBadge),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: colors.onUrgentBadge,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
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
      return SecondaryButton(
        onPressed: onTake,
        icon: Icons.photo_camera,
        label: l10n.takeAfterPhoto,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _PhotoImage(jpeg: jpeg, label: l10n.afterPhoto),
        const SizedBox(height: 12),
        SecondaryButton(
          onPressed: onTake,
          icon: Icons.photo_camera,
          label: l10n.retakeAfterPhoto,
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
      borderRadius: BorderRadius.circular(16),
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

/// A card with a small title above its parts.
class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                title,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            for (final child in children) ...[
              const SizedBox(height: 12),
              child,
            ],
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

/// A message instead of the details: the issue did not load or is gone.
class _Problem extends StatelessWidget {
  const _Problem({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: MessageCard(icon: icon, title: text),
    ),
  );
}

/// "From the resident": what the residents wrote, when it adds something to
/// the AI text. While it loads, without a connection or after an error there
/// is nothing here: the task itself is complete without it.
class _FromResidents extends StatelessWidget {
  const _FromResidents({required this.texts, required this.issue});

  final Future<List<ResidentText>>? texts;
  final Issue issue;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return FutureBuilder(
      future: texts,
      builder: (context, snapshot) {
        final shown = textsForCrew(snapshot.data ?? const [], issue);
        if (shown.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 12),
            Semantics(
              header: true,
              child: Text(
                AppLocalizations.of(context).fromResidents(shown.length),
                style: theme.titleSmall,
              ),
            ),
            for (final text in shown)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.chat_bubble_outline,
                      size: 20,
                      color: context.appColors.mutedText,
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: Text(text, style: theme.bodyLarge)),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Type, severity pill, reporters, opening date, place, the AI description and
/// what the residents wrote.
class _IssueHeaderCard extends StatelessWidget {
  const _IssueHeaderCard({
    required this.issue,
    required this.languageCode,
    required this.residentTexts,
  });

  final Issue issue;
  final Future<List<ResidentText>>? residentTexts;
  final String languageCode;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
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
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Icon(issue.type.icon, color: theme.colorScheme.primary),
                Text(issue.type.label(l10n), style: theme.textTheme.titleLarge),
                SeverityLabel(severity: issue.severity),
                if (issue.isUrgent) const UrgentBadge(),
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
              IssuePriorityLine(issue: issue),
            ],
            const Divider(height: 24),
            // place is optional (display only); real issues may not have it.
            if (issue.place case final place?) ...[
              info(Icons.location_on_outlined, place),
              const SizedBox(height: 8),
            ],
            // Empty when the AI did not classify the photo.
            if (issue.descriptionFor(languageCode) case final text
                when text.isNotEmpty)
              Text(text, style: theme.textTheme.bodyLarge),
            _FromResidents(texts: residentTexts, issue: issue),
          ],
        ),
      ),
    );
  }
}
