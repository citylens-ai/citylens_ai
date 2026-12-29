import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';

/// The camera preview with the "ghost" of the original photo on top
/// (SF-5, FR-45, US-21): the report photo at 35% opacity, so the crew can
/// take the "after" photo from the same angle.
///
/// The ghost is only drawn on the screen. The saved photo comes from the
/// camera alone, so it never contains this layer. [preview] is the camera
/// preview (a placeholder in widget tests).
class GhostCameraView extends StatefulWidget {
  const GhostCameraView({super.key, required this.preview, this.original});

  /// How strongly the original photo shows (PRD FR-45: 35%).
  static const double ghostOpacity = 0.35;

  final Widget preview;

  /// The original photo; null when the issue has none or it did not load.
  /// Then the camera works as usual, with a short note (US-21).
  final Uint8List? original;

  @override
  State<GhostCameraView> createState() => _GhostCameraViewState();
}

class _GhostCameraViewState extends State<GhostCameraView> {
  bool _ghostVisible = true;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final original = widget.original;

    return Stack(
      children: [
        Center(
          // The Stack takes the size of the preview, so the ghost covers
          // exactly the camera picture.
          child: Stack(
            children: [
              widget.preview,
              if (original != null && _ghostVisible)
                Positioned.fill(
                  // The ghost never takes taps meant for the camera.
                  child: IgnorePointer(
                    child: Opacity(
                      opacity: GhostCameraView.ghostOpacity,
                      child: Image.memory(
                        original,
                        fit: BoxFit.cover,
                        gaplessPlayback: true,
                        // A broken original must not block the photo.
                        errorBuilder: (context, error, stack) =>
                            const SizedBox.shrink(),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Positioned(
          top: 12,
          left: 12,
          right: 12,
          child: Center(
            child: original == null
                ? _Note(text: l10n.noGhostPhoto)
                : FilledButton.tonalIcon(
                    // As wide as its text: it covers less of the preview.
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      shape: const StadiumBorder(),
                    ),
                    onPressed: () =>
                        setState(() => _ghostVisible = !_ghostVisible),
                    icon: Icon(
                      _ghostVisible ? Icons.visibility_off : Icons.visibility,
                    ),
                    label: Text(
                      _ghostVisible ? l10n.hideGhostPhoto : l10n.showGhostPhoto,
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.black54,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white, fontSize: 16),
        ),
      ),
    );
  }
}
