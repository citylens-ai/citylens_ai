import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../data/app_services.dart';
import '../../l10n/app_localizations.dart';
import '../../models/issue.dart';
import '../../theme.dart';
import '../../widgets/app_buttons.dart';
import '../close_task/issue_photos.dart';

/// Before and after the repair (S-9, FR-48): the original photo lies on the
/// "after" photo, and a slider decides how much of it is shown.
///
/// Both photos were blurred on the phone that took them (FR-23). The rules let
/// a resident read only these two, for 7 days.
class BeforeAfter extends StatefulWidget {
  const BeforeAfter({super.key, required this.issue});

  final Issue issue;

  @override
  State<BeforeAfter> createState() => _BeforeAfterState();
}

class _BeforeAfterState extends State<BeforeAfter> {
  Future<(Uint8List, Uint8List)?>? _photos;

  /// How much of the picture is "before", from 0 to 1.
  double _before = 0.5;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _photos ??= _load();
  }

  /// Null when one of them is missing or refused: half a comparison would only
  /// confuse.
  Future<(Uint8List, Uint8List)?> _load() async {
    final issues = AppServices.of(context).issues;
    final beforeId = widget.issue.photoId;
    if (beforeId == null) return null;
    try {
      final (before, after) = await (
        issues.getPhoto(beforeId),
        issues.getPhoto(issues.afterPhotoId(widget.issue.id)),
      ).wait;
      return before == null || after == null ? null : (before.jpeg, after.jpeg);
    } catch (e) {
      debugPrint('Before and after: $e');
      return null;
    }
  }

  void _retry() {
    final photos = _load();
    // Braces: setState must not get the Future back.
    setState(() {
      _photos = photos;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return FutureBuilder(
      future: _photos,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const SizedBox(
            height: 220,
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final photos = snapshot.data;
        if (photos == null) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PhotoNote(l10n.beforeAfterUnavailable),
              const SizedBox(height: 12),
              SecondaryButton(
                label: l10n.tryAgain,
                icon: Icons.refresh,
                onPressed: _retry,
              ),
            ],
          );
        }
        final (before, after) = photos;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _picture(l10n, before, after),
            // The slider starts on the right in Hebrew and Arabic, and so does
            // the "before" part of the picture.
            Slider(
              value: _before,
              onChanged: (value) => setState(() => _before = value),
              inactiveColor: context.appColors.cardBorder,
              semanticFormatterCallback: (value) =>
                  l10n.beforeAfterValue((value * 100).round()),
            ),
            Text(
              l10n.beforeAfterHint,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: context.appColors.mutedText),
            ),
          ],
        );
      },
    );
  }

  Widget _picture(AppLocalizations l10n, Uint8List before, Uint8List after) =>
      Stack(
        children: [
          PhotoImage(jpeg: after, label: l10n.afterLabel),
          Positioned.fill(
            child: ClipRect(
              clipper: _StartPart(_before, Directionality.of(context)),
              child: PhotoImage(jpeg: before, label: l10n.beforeLabel),
            ),
          ),
          if (_before > 0)
            PositionedDirectional(
              top: 8,
              start: 8,
              child: _PhotoTag(l10n.beforeLabel),
            ),
          if (_before < 1)
            PositionedDirectional(
              top: 8,
              end: 8,
              child: _PhotoTag(l10n.afterLabel),
            ),
        ],
      );
}

/// Keeps only the first [part] of the width, from the start of the line.
class _StartPart extends CustomClipper<Rect> {
  const _StartPart(this.part, this.direction);

  final double part;
  final TextDirection direction;

  @override
  Rect getClip(Size size) {
    final width = size.width * part;
    return direction == TextDirection.ltr
        ? Rect.fromLTWH(0, 0, width, size.height)
        : Rect.fromLTWH(size.width - width, 0, width, size.height);
  }

  @override
  bool shouldReclip(_StartPart old) =>
      old.part != part || old.direction != direction;
}

/// "Before" or "After" on the photo. The image already says it to a screen
/// reader.
class _PhotoTag extends StatelessWidget {
  const _PhotoTag(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return ExcludeSemantics(
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: colors.calmTint,
          shape: StadiumBorder(side: BorderSide(color: colors.calmAccent)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Text(
            text,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: colors.onCalmTint,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}
