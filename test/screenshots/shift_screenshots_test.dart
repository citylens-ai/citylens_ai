// Pictures of S-10 and of S-2 during a shift (SF-26), in three languages, for a
// review without a phone. Drawn by a widget test, with the fonts of a phone.
// The map tiles are empty: a test has no network.
//
// Skipped in a normal `flutter test`. The folder is outside the repo:
//   flutter test test/screenshots/shift_screenshots_test.dart \
//     --dart-define=SHOTS=C:/dev/citylens_reports/night_shots

import 'package:citylens_ai/app.dart';
import 'package:citylens_ai/data/mock_data.dart';
import 'package:citylens_ai/features/daily_route/daily_route_controller.dart';
import 'package:citylens_ai/features/shift_start/shift_store.dart';
import 'package:citylens_ai/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../fake_auth_repository.dart';
import '../fake_issue_repository.dart';
import '../fakes/fake_location_service.dart';
import '../fakes/fake_photo_processor.dart';
import '../widget_test.dart' show logIn;
import 'shots.dart';

void main() {
  prepareShots();

  for (final shot in shotSettings) {
    testWidgets('S-10 and S-2, ${shot.name}', (tester) async {
      final l10n = lookupAppLocalizations(Locale(shot.language));
      final issues = FakeIssueRepository();
      mockRouteIssues.forEach(issues.put);
      await startShot(
        tester,
        shot,
        CityLensApp(
          authRepository: FakeAuthRepository(),
          issueRepository: issues,
          photoProcessor: FakePhotoProcessor(),
          locationService: FakeLocationService(),
          shiftStore: const ShiftStore(),
        ),
      );
      await logIn(tester, 'crew@test.com', loginLabel: l10n.login);
      await saveShot(tester, 'S-10_${shot.name}');
      await tester.drag(find.byType(ListView).last, const Offset(0, -2000));
      await saveShot(tester, 'S-10_end_${shot.name}');
      issues.offline = true;
      await tester.pumpAndSettle();
      await tester.pump(DailyRouteController.offlineAfter);
      await tester.drag(find.byType(ListView).last, const Offset(0, 4000));
      await saveShot(tester, 'S-10_offline_${shot.name}');
      issues.offline = false;
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.startShift));
      await saveShot(tester, 'S-2_shift_${shot.name}');
      await tester.tap(find.text(l10n.materialsTitle));
      await saveShot(tester, 'S-2_materials_${shot.name}');
      await tester.tapAt(const Offset(180, 30));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.endShift));
      await saveShot(tester, 'S-2_end_${shot.name}');
      endShots();
    }, skip: shotsFolder.isEmpty);
  }
}
