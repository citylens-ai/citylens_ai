// "For a period" on S-8 is readable in light and dark (SF-27). In a file of its
// own: the measurement needs the wide default font.

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import 'contrast_test.dart' show expectReadable;
import 'period_rig.dart';

void main() {
  setUpAll(initializeDateFormatting);

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('readable, ${mode.name}', (tester) async {
      await pumpPeriodTab(
        tester,
        size: const Size(400, 2800),
        pixelRatio: 3,
        mode: mode,
      );
      await expectReadable(tester, 'S-8 for a period');
    });

    testWidgets('no data is readable, ${mode.name}', (tester) async {
      await pumpPeriodTab(
        tester,
        size: const Size(400, 2800),
        pixelRatio: 3,
        mode: mode,
        issues: [],
      );
      await expectReadable(tester, 'S-8 without data');
    });
  }
}
