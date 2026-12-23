import 'dart:io';

import 'package:flutter/services.dart';

/// Loads the fonts an Android phone uses, so text is not drawn as boxes.
///
/// Android draws Latin text with Roboto, and Hebrew and Arabic letters with
/// Noto Sans Hebrew and Noto Sans Arabic. flutter_tester does not fall back
/// from one font to another, so test/screenshots/fonts/merge_fonts.py merged
/// the three into one file per weight,
/// registered here as "Roboto" (the family of the app's text theme).
/// The Material icons come from the Flutter SDK.
Future<void> loadPhoneFonts() async {
  Future<void> load(String family, List<String> paths) async {
    final loader = FontLoader(family);
    for (final path in paths) {
      final bytes = File(path).readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }

  await load('Roboto', [
    for (final weight in ['Regular', 'Medium', 'Bold'])
      'test/screenshots/fonts/RobotoNoto-$weight.ttf',
  ]);

  // flutter_tester runs from <flutter>/bin/cache/artifacts/engine/<platform>/.
  final artifacts = File(Platform.resolvedExecutable).parent.parent.parent;
  await load('MaterialIcons', [
    '${artifacts.path}/material_fonts/materialicons-regular.otf',
  ]);
}
