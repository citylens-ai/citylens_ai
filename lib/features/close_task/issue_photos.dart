import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../data/app_services.dart';
import '../../l10n/app_localizations.dart';
import '../../models/issue.dart';
import '../../models/photo.dart';
import '../../theme.dart';
import 'resident_texts.dart';

/// All photos of an issue, for the staff (S-5 and S-8, FR-76): swipe, or use
/// the arrows. With one photo it looks as before: the photo and nothing else.
///
/// A photo is read from the server only when the user gets to it, because each
/// one is a few hundred KB (free quota, R-11).
class IssuePhotos extends StatefulWidget {
  const IssuePhotos({
    super.key,
    required this.issue,
    required this.reports,
    this.first,
    this.height = 220,
  });

  final Issue issue;

  /// The reports of the issue. While they load, or without a connection, only
  /// the photo of the issue itself is here.
  final Future<List<IssueReport>>? reports;

  /// The photo of the issue, when the screen already asked for it.
  final Future<Photo?>? first;
  final double height;

  @override
  State<IssuePhotos> createState() => _IssuePhotosState();
}

class _IssuePhotosState extends State<IssuePhotos> {
  final _pages = PageController();
  final Map<String, Future<Photo?>> _photos = {};
  List<IssueReport> _reports = const [];
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _listen();
  }

  @override
  void didUpdateWidget(IssuePhotos oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reports != widget.reports) _listen();
  }

  void _listen() {
    widget.reports?.then((reports) {
      if (mounted) setState(() => _reports = reports);
      // After an error the photo of the issue is still here.
    }, onError: (Object _) {});
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<Photo?> _photo(String id) => _photos[id] ??=
      (id == widget.issue.photoId ? widget.first : null) ??
      AppServices.of(context).issues.getPhoto(id);

  void _go(int page) => _pages.animateToPage(
    page,
    duration: const Duration(milliseconds: 250),
    curve: Curves.easeOut,
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ids = photosForStaff(_reports, widget.issue);
    if (ids.isEmpty) return PhotoNote(l10n.noOriginalPhoto);
    if (ids.length == 1) {
      return _LoadedPhoto(
        photo: _photo(ids.single),
        label: l10n.originalPhoto,
        height: widget.height,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: widget.height,
          child: PageView.builder(
            controller: _pages,
            itemCount: ids.length,
            onPageChanged: (page) => setState(() => _page = page),
            itemBuilder: (context, index) => _LoadedPhoto(
              photo: _photo(ids[index]),
              label: l10n.photoOf(index + 1, ids.length),
              height: widget.height,
            ),
          ),
        ),
        Row(
          children: [
            // These icons turn around by themselves in Hebrew and Arabic.
            IconButton(
              tooltip: l10n.previousPhoto,
              onPressed: _page > 0 ? () => _go(_page - 1) : null,
              icon: const Icon(Icons.arrow_back),
            ),
            Expanded(
              child: Text(
                l10n.photoOf(_page + 1, ids.length),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: context.appColors.mutedText),
              ),
            ),
            IconButton(
              tooltip: l10n.nextPhoto,
              onPressed: _page < ids.length - 1 ? () => _go(_page + 1) : null,
              icon: const Icon(Icons.arrow_forward),
            ),
          ],
        ),
      ],
    );
  }
}

/// One photo: loading, the image, "no photo" or an error.
class _LoadedPhoto extends StatelessWidget {
  const _LoadedPhoto({
    required this.photo,
    required this.label,
    required this.height,
  });

  final Future<Photo?> photo;
  final String label;
  final double height;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return FutureBuilder<Photo?>(
      future: photo,
      builder: (context, snapshot) {
        if (snapshot.hasError) return PhotoNote(l10n.originalPhotoLoadError);
        if (snapshot.connectionState != ConnectionState.done) {
          return SizedBox(
            height: height,
            child: const Center(child: CircularProgressIndicator()),
          );
        }
        final jpeg = snapshot.data?.jpeg;
        if (jpeg == null) return PhotoNote(l10n.noOriginalPhoto);
        return PhotoImage(jpeg: jpeg, label: label, height: height);
      },
    );
  }
}

class PhotoImage extends StatelessWidget {
  const PhotoImage({
    super.key,
    required this.jpeg,
    required this.label,
    this.height = 220,
  });

  final Uint8List jpeg;
  final String label;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Image.memory(
        jpeg,
        height: height,
        width: double.infinity,
        fit: BoxFit.cover,
        semanticLabel: label,
        // Bytes that are not a valid image show a note, not a crash.
        errorBuilder: (context, error, stack) =>
            PhotoNote(AppLocalizations.of(context).originalPhotoLoadError),
      ),
    );
  }
}

/// Why there is no photo.
class PhotoNote extends StatelessWidget {
  const PhotoNote(this.text, {super.key});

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
