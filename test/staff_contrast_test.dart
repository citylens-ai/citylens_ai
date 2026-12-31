// NFR-10 on the staff screens (SF-20, SF-21), in light and in dark mode. Not
// in staff_screens_test.dart: that file loads the fonts of a phone, and the
// thin edges of their letters make the measured contrast lower.

import 'package:citylens_ai/features/auth/chosen_role.dart';
import 'package:citylens_ai/features/auth/user_role.dart';
import 'package:citylens_ai/features/staff/staff_repository.dart';
import 'package:citylens_ai/l10n/app_localizations_he.dart';
import 'package:citylens_ai/locale_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'contrast_test.dart' show expectReadable, startApp;
import 'fake_auth_repository.dart';
import 'fakes/fake_staff_repository.dart';
import 'fakes/map_cache.dart';
import 'widget_test.dart' show logIn;

final _l10n = AppLocalizationsHe();

void main() {
  setUpAll(mockMapCache);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    setAppLanguage('he');
  });

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(text).first);
    await tester.pumpAndSettle();
  }

  Future<void> openMenu(WidgetTester tester, String title) async {
    tester.state<ScaffoldState>(find.byType(Scaffold).last).openDrawer();
    await tester.pumpAndSettle();
    await tapText(tester, title);
  }

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('${mode.name}: the screens of the manager', (tester) async {
      chosenRole.value = UserRole.manager;
      final staff = FakeStaffRepository([
        const StaffMember(uid: 'a', name: 'Adam', code: 'ABCD2345'),
        const StaffMember(uid: 'b', name: 'Bana', active: false),
      ]);
      await startApp(tester, mode, staff: staff);
      await logIn(tester, 'manager@test.com');
      await openMenu(tester, _l10n.staffTitle);
      await expectReadable(tester, 'S-13');
      staff.failNext = StaffFailure.network;
      await tapText(tester, _l10n.staffRestore);
      await expectReadable(tester, 'S-13 with an error');
      await tapText(tester, _l10n.staffAdd);
      await expectReadable(tester, 'S-14');
      await tester.enterText(find.byType(TextFormField).first, 'Dana');
      await tapText(tester, _l10n.staffCreate);
      await expectReadable(tester, 'S-14, the password');
    });

    testWidgets('${mode.name}: the screens of a worker', (tester) async {
      chosenRole.value = UserRole.crew;
      final auth = FakeAuthRepository()
        ..addWorker('w@test.com', code: 'ABCD2345')
        ..waitingEmails['w@test.com'] = 'new@test.com';
      await startApp(tester, mode, auth: auth);
      await logIn(tester, 'ZZZZ9999');
      await expectReadable(tester, 'S-1 with a wrong code');
      await logIn(tester, 'ABCD2345');
      await expectReadable(tester, 'the first password');
      await tapText(tester, _l10n.firstPasswordKeep);
      await openMenu(tester, _l10n.profileTitle);
      await expectReadable(tester, 'S-12 of a worker');
      auth.setRemoved('w@test.com', true);
      await tester.pumpAndSettle();
      await expectReadable(tester, 'a removed worker');
    });
  }
}
