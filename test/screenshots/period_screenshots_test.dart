// Pictures of "For a period" on S-8 (SF-27). See shift_screenshots_test.dart.
//   flutter test test/screenshots/period_screenshots_test.dart \
//     --dart-define=SHOTS=C:/dev/citylens_reports/night_shots

import 'package:citylens_ai/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../period_rig.dart';
import 'shots.dart';

void main() {
  prepareShots();

  for (final shot in shotSettings) {
    testWidgets('S-8 for a period, ${shot.name}', (tester) async {
      final l10n = lookupAppLocalizations(Locale(shot.language));
      await startShot(
        tester,
        shot,
        periodApp(language: shot.language, mode: shot.mode),
      );
      await saveShot(tester, 'S-8_now_${shot.name}');
      final list = tester
          .stateList<ScrollableState>(find.byType(Scrollable))
          .firstWhere((s) => s.axisDirection == AxisDirection.down)
          .position;
      list.jumpTo(list.maxScrollExtent);
      await saveShot(tester, 'S-8_period_${shot.name}');
      await tester.ensureVisible(find.text(l10n.periodOwnDates));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.periodOwnDates));
      await saveShot(tester, 'S-8_dates_${shot.name}');
      endShots();
    }, skip: shotsFolder.isEmpty);
  }
}
