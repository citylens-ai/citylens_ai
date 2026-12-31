import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../theme.dart';
import '../../widgets/ai_corner_frame.dart';
import '../../widgets/app_buttons.dart';
import 'classification.dart';
import 'new_report_controller.dart';
import 'photo_blur_badge.dart';

/// S-6: the large photo area (FR-4). Before the photo the whole area is one
/// button that opens the camera, with the gallery under it; after it, the
/// blurred main photo and "retake". The other photos are in ReportMorePhotos.
class ReportPhotoArea extends StatelessWidget {
  const ReportPhotoArea({super.key, required this.controller});

  final NewReportController controller;

  static final BorderRadius _radius = BorderRadius.circular(24);

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      // 4:3, like a photo, but never most of a wide or lying screen.
      final height = (constraints.maxWidth * 3 / 4).clamp(160.0, 320.0);
      // Before the photo: about a third of the screen. Less on a small phone,
      // so the next cards are visible under it.
      final screen = MediaQuery.sizeOf(context).height;
      final before = (screen * (screen < 700 ? 0.28 : 0.36)).clamp(
        160.0,
        360.0,
      );
      if (controller.step == ReportStep.processing) {
        return _working(context, before);
      }
      return controller.photo == null
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // The button below is part of this third of the screen.
                _empty(context, before - 56),
                const SizedBox(height: 8),
                SecondaryButton(
                  onPressed: controller.addPhotoFromGallery,
                  icon: Icons.photo_library_outlined,
                  label: AppLocalizations.of(context).chooseFromGallery,
                ),
              ],
            )
          : _photo(context, height);
    },
  );

  Widget _empty(BuildContext context, double height) {
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;
    final text = Theme.of(context).textTheme;
    // A real button, so a screen reader and the keyboard can use it. The
    // height is a minimum: with large text the area grows.
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        minimumSize: Size(double.infinity, height),
        padding: const EdgeInsets.all(20),
        backgroundColor: Color.alphaBlend(
          colors.calmTint.withValues(alpha: 0.45),
          colors.surfaceCard,
        ),
        shape: RoundedRectangleBorder(borderRadius: _radius),
      ),
      onPressed: controller.takePhoto,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 36,
            backgroundColor: colors.calmTint,
            foregroundColor: colors.onCalmTint,
            child: const Icon(Icons.photo_camera_outlined, size: 36),
          ),
          const SizedBox(height: 12),
          Text(
            l10n.takePhoto,
            style: text.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            l10n.takePhotoHint,
            style: text.bodyMedium?.copyWith(color: colors.mutedText),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _frame(BuildContext context, Widget child) => Material(
    color: context.appColors.surfaceCard,
    shape: RoundedRectangleBorder(
      borderRadius: _radius,
      side: BorderSide(color: context.appColors.cardBorder),
    ),
    clipBehavior: Clip.antiAlias,
    child: child,
  );

  Widget _working(BuildContext context, double height) => _frame(
    context,
    ConstrainedBox(
      constraints: BoxConstraints(minHeight: height),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(
              AppLocalizations.of(context).processingPhoto,
              style: Theme.of(context).textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    ),
  );

  Widget _photo(BuildContext context, double height) {
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;
    final photo = SizedBox(
      width: double.infinity,
      height: height,
      // The blurred photo, the same bytes that will be saved.
      child: Image.memory(
        controller.photo!,
        fit: BoxFit.cover,
        semanticLabel: l10n.photoOfReport,
        errorBuilder: (context, error, stack) =>
            const Icon(Icons.broken_image_outlined, size: 48),
      ),
    );
    final level = controller.suggestion?.level;
    // The corners mark what the AI looked at, only when it found something.
    final marked =
        controller.classifying ||
        level == SuggestionLevel.confident ||
        level == SuggestionLevel.unsure;
    return _frame(
      context,
      Stack(
        alignment: AlignmentDirectional.bottomEnd,
        children: [
          if (marked) AiCornerFrame(child: photo) else photo,
          // At the top, away from "retake" at the bottom.
          const PositionedDirectional(
            top: 20,
            start: 20,
            end: 20,
            child: Align(
              alignment: AlignmentDirectional.topStart,
              child: PhotoBlurBadge(),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton.outlined(
                  style: IconButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    backgroundColor: colors.surfaceCard,
                  ),
                  tooltip: l10n.removePhoto,
                  onPressed: controller.canChangePhotos
                      ? () => controller.removePhoto(0)
                      : null,
                  icon: const Icon(Icons.delete_outline),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      backgroundColor: colors.surfaceCard,
                      // Readable on the card color also while it is disabled.
                      disabledForegroundColor: colors.mutedText,
                    ),
                    onPressed: controller.canChangePhotos
                        ? controller.takePhoto
                        : null,
                    icon: const Icon(Icons.replay),
                    label: Text(l10n.retakePhoto),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
