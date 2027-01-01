// The warning of SF-24 and the saved answer are readable in light and dark.
// In a file of its own: the measurement needs the wide default font.

import 'dart:typed_data';

import 'package:citylens_ai/features/close_task/repair_check.dart';
import 'package:citylens_ai/features/close_task/repair_checker.dart';
import 'package:citylens_ai/features/close_task/repair_dialog.dart';
import 'package:citylens_ai/features/close_task/repair_check_card.dart';
import 'package:citylens_ai/data/app_services.dart';
import 'package:citylens_ai/app.dart';
import 'package:citylens_ai/features/appearance/appearance_controller.dart';
import 'package:citylens_ai/features/daily_route/task_card.dart';
import 'package:citylens_ai/l10n/app_localizations.dart';
import 'package:citylens_ai/locale_controller.dart';
import 'package:citylens_ai/models/photo.dart';
import 'package:citylens_ai/data/mock_data.dart';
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
      tester.view.physicalSize = const Size(400, 900) * 3;
      addTearDown(tester.view.reset);
      setAppLanguage('he');
      appAppearance.value = mode;
      addTearDown(() => appAppearance.value = ThemeMode.system);
      final l10n = lookupAppLocalizations(const Locale('he'));
      final task = mockRouteIssues.first;
      final issues = FakeIssueRepository()
        ..put(task)
        ..setPhoto(task.id, 'before')
        ..putPhoto(
          Photo(
            id: 'before',
            issueId: task.id,
            takenBy: 'r',
            kind: PhotoKind.report,
            takenAt: DateTime(2026, 12, 10),
            jpeg: Uint8List(1),
          ),
        );
      await tester.pumpWidget(
        CityLensApp(
          authRepository: FakeAuthRepository(),
          issueRepository: issues,
          photoProcessor: FakePhotoProcessor(),
          locationService: FakeLocationService(),
          repairChecker: RepairChecker(
            modelCall: (_, _, _) async =>
                '{"result": "not_fixed", "confidence": 0.8}',
          ),
        ),
      );
      await tester.pumpAndSettle();
      await logIn(tester, 'crew@test.com');
      await tester.tap(find.byType(TaskCard).first);
      await tester.pumpAndSettle();

      final context = tester.element(find.text(l10n.taskDetailsTitle));
      final decision = confirmRepair(
        context,
        issue: issues.issues[task.id]!,
        original: AppServices.of(context).issues.getPhoto('before'),
        after: Uint8List(1),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.repairReasonOther));
      await tester.pumpAndSettle();
      await expectReadable(
        tester,
        'the warning',
        within: find.byType(AlertDialog),
      );
      await tester.tap(find.text(l10n.repairCloseAnyway));
      await tester.pumpAndSettle();
      final check = (await decision)!.check!;
      expect(check.reason, CloseReason.other);

      await issues.closeIssue(
        issueId: task.id,
        closedBy: 'crew',
        afterPhotoId: 'after',
        jpeg: Uint8List(1),
        check: check,
      );
      await tester.pumpAndSettle();
      await expectReadable(
        tester,
        'the saved answer',
        within: find.byType(RepairCheckCard),
      );
    });
  }
}
