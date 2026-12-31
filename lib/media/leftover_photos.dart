import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

final _uuid = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}',
);

String _nameOf(FileSystemEntity entry) =>
    entry.uri.pathSegments.lastWhere((segment) => segment.isNotEmpty);

/// Deletes the original photos that a closed or killed app left behind
/// (FR-23: an original never stays on the phone). Call it when the app
/// starts, before any camera or gallery can be open.
Future<void> deleteLeftoverPhotos() async {
  // On a computer the temporary folder is shared with every other program.
  if (!Platform.isAndroid && !Platform.isIOS) return;
  try {
    await deleteLeftoverPhotosIn(await getTemporaryDirectory());
    // On Android this is another folder of the app: the PhotoProcessor works
    // there.
    await deleteLeftoverPhotosIn(Directory.systemTemp);
  } catch (e) {
    debugPrint('Could not look for leftover photos: $e');
  }
}

/// Only names that image_picker, the camera plugin and our PhotoProcessor
/// give. Everything else in the folder (the tiles of the map) stays.
@visibleForTesting
Future<void> deleteLeftoverPhotosIn(Directory folder) async {
  if (!await folder.exists()) return;
  await for (final entry in folder.list(followLinks: false)) {
    final name = _nameOf(entry);
    final isPhoto = switch (entry) {
      Directory() => _uuid.hasMatch(name) || name.startsWith('citylens_photo_'),
      File() =>
        (_uuid.hasMatch(name) || name.startsWith(RegExp('scaled_|CAP'))) &&
            RegExp(
              r'\.(jpe?g|png|heic|webp)$',
              caseSensitive: false,
            ).hasMatch(name),
      _ => false,
    };
    if (isPhoto) await _delete(entry);
  }
}

/// image_picker copies a gallery photo into its own folder, makes a smaller
/// copy of it next to that folder, and forgets the first one. [pickedPath] is
/// the smaller copy, which stays; the PhotoProcessor deletes it.
Future<void> deletePickedOriginals(String pickedPath) async {
  try {
    await for (final entry in File(
      pickedPath,
    ).parent.list(followLinks: false)) {
      if (entry is Directory && _uuid.hasMatch(_nameOf(entry))) {
        await _delete(entry);
      }
    }
  } on FileSystemException catch (e) {
    debugPrint('Could not delete the copy of a gallery photo: $e');
  }
}

Future<void> _delete(FileSystemEntity entry) async {
  try {
    await entry.delete(recursive: true);
  } on FileSystemException catch (e) {
    debugPrint('Could not delete a leftover photo: $e');
  }
}
