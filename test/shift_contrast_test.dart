// S-10, the shift on S-2 and their messages are readable in light and dark
// (SF-26). In a file of its own: the measurement needs the wide default font.

import 'package:citylens_ai/app.dart';
import 'package:citylens_ai/data/mock_data.dart';
import 'package:citylens_ai/features/appearance/appearance_controller.dart';
import 'package:citylens_ai/features/daily_route/daily_route_controller.dart';
import 'package:citylens_ai/features/shift_start/shift_store.dart';
import 'package:citylens_ai/l10n/app_localizations.dart';
import 'package:citylens_ai/locale_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'contrast_test.dart' show expectReadable;
import 'fake_auth_repository.dart';
import 'fake_issue_repository.dart';
import 'fakes/fake_location_service.dart';
import 'fakes/fake_photo_processor.dart';
import 'fakes/map_cache.dart';
import 'widget_test.dart' show logIn;

void main() {
  setUpAll(mockMapCache);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('readable, ${mode.name}', (tester) async {
      tester.view.devicePixelRatio = 3;
      tester.view.physicalSize = const Size(400, 2800) * 3;
      addTearDown(tester.view.reset);
      setAppLanguage('he');
      appAppearance.value = mode;
      addTearDown(() => appAppearance.value = ThemeMode.system);
      final l10n = lookupAppLocalizations(const Locale('he'));
      final issues = FakeIssueRepository()..offline = true;
      mockRouteIssues.forEach(issues.put);
      await tester.pumpWidget(
        CityLensApp(
          authRepository: FakeAuthRepository(),
          issueRepository: issues,
          photoProcessor: FakePhotoProcessor(),
          locationService: FakeLocationService(),
          shiftStore: const ShiftStore(),
        ),
      );
      await tester.pumpAndSettle();
      await logIn(tester, 'crew@test.com');
      await tester.pump(DailyRouteController.offlineAfter);
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.materialColdAsphalt));
      await tester.pumpAndSettle();
      expect(find.text(l10n.routeMayBeOld), findsOneWidget);
      await expectReadable(tester, 'S-10');

      await tester.tap(find.text(l10n.startShift));
      await tester.pumpAndSettle();
      await expectReadable(tester, 'S-2 during a shift');
      await tester.tap(find.text(l10n.endShift));
      await tester.pumpAndSettle();
      await expectReadable(
        tester,
        'end the shift',
        within: find.byType(AlertDialog),
      );
    });
  }
}
