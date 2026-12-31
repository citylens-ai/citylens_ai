// S-3 and S-4 (SF-12) are readable in light and dark. In a file of its own:
// the measurement needs the wide default font, not the fonts of a phone.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'contrast_test.dart' show expectReadable;
import 'drive_screens_test.dart' show capture, l10n, openRoute, startDrive;
import 'fakes/map_cache.dart';
import 'widget_test.dart' show tapText;

void main() {
  setUpAll(mockMapCache);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('readable, ${mode.name}', (tester) async {
      await openRoute(tester, mode: mode, language: 'he');
      await expectReadable(tester, 'S-2 with start drive');
      await startDrive(tester);
      await expectReadable(tester, 'S-3, no signal');
      await capture(tester);
      await expectReadable(tester, 'S-3, standing');
      await tester.tap(find.text(l10n.endDrive));
      await tester.pumpAndSettle();
      await expectReadable(
        tester,
        'end drive',
        within: find.byType(AlertDialog),
      );
      await tester.tap(find.text(l10n.endDrive).last);
      await tester.pumpAndSettle();
      await expectReadable(tester, 'S-4');
      await tapText(tester, l10n.correctFinding);
      await expectReadable(
        tester,
        'correct a finding',
        within: find.byType(BottomSheet),
      );
      await tapText(tester, '5');
      await tapText(tester, l10n.saveChanges);
      await expectReadable(tester, 'S-4, corrected');
      await tapText(tester, l10n.reject);
      await expectReadable(tester, 'rejected', within: find.byType(SnackBar));
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
      await expectReadable(tester, 'S-4, empty');
    });
  }
}
