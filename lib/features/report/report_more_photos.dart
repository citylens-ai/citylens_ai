import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../theme.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/notice_box.dart';
import 'new_report_controller.dart';
import 'report.dart';

/// S-6: the other photos of the report (FR-73). Add up to two, choose which
/// photo is the main one, or remove one.
class ReportMorePhotos extends StatelessWidget {
  const ReportMorePhotos({super.key, required this.controller});

  final NewReportController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context).textTheme;
    final photos = controller.photos;
    final muted = theme.bodyMedium?.copyWith(
      color: context.appColors.mutedText,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.addPhotoTitle, style: theme.titleMedium),
            Text(
              l10n.photosCount(photos.length, Report.maxPhotos),
              style: muted,
            ),
            for (final (index, photo) in photos.indexed)
              if (index > 0) ...[
                const SizedBox(height: 8),
                _ExtraPhoto(controller: controller, index: index, photo: photo),
              ],
            if (controller.addingPhoto) ...[
              const SizedBox(height: 12),
              NoticeBox(text: l10n.processingPhoto, isWorking: true),
            ],
            if (photos.length > 1) ...[
              const SizedBox(height: 8),
              Text(l10n.mainPhotoHint, style: muted),
            ],
            if (photos.length < Report.maxPhotos) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      label: l10n.takeAnotherPhotoLabel,
                      child: SecondaryButton(
                        onPressed: controller.canAddPhoto
                            ? controller.addPhotoFromCamera
                            : null,
                        icon: Icons.add_a_photo_outlined,
                        label: l10n.takeAnotherPhoto,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Semantics(
                      label: l10n.galleryButtonLabel,
                      child: SecondaryButton(
                        onPressed: controller.canAddPhoto
                            ? controller.addPhotoFromGallery
                            : null,
                        icon: Icons.photo_library_outlined,
                        label: l10n.galleryButton,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ExtraPhoto extends StatelessWidget {
  const _ExtraPhoto({
    required this.controller,
    required this.index,
    required this.photo,
  });

  final NewReportController controller;
  final int index;
  final DraftPhoto photo;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final canChange = controller.canChangePhotos;
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.memory(
            photo.jpeg,
            width: 72,
            height: 72,
            fit: BoxFit.cover,
            // Only what 72 px need, not the whole photo.
            cacheWidth: 216,
            semanticLabel: l10n.extraPhoto(index + 1),
            errorBuilder: (context, error, stack) => const SizedBox.square(
              dimension: 72,
              child: Icon(Icons.broken_image_outlined),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: canChange ? () => controller.makeMain(index) : null,
              icon: const Icon(Icons.star_outline),
              label: Text(l10n.makeMainPhoto),
            ),
          ),
        ),
        IconButton(
          tooltip: l10n.removePhoto,
          onPressed: canChange ? () => controller.removePhoto(index) : null,
          icon: const Icon(Icons.delete_outline),
        ),
      ],
    );
  }
}
