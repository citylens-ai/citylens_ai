// "Today, 08:30" in S-7 (SF-2).

import 'package:citylens_ai/features/report/report_date_text.dart';
import 'package:citylens_ai/l10n/app_localizations.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  // Loads the month names of the three languages, like the app does.
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    for (final language in ['he', 'ar', 'en']) {
      await GlobalMaterialLocalizations.delegate.load(Locale(language));
    }
  });

  final now = DateTime(2026, 12, 13, 9, 5);
  String text(String language, DateTime at, [DateTime? on]) => reportDateText(
    lookupAppLocalizations(Locale(language)),
    at,
    now: on ?? now,
  );

  test('today, yesterday, and older, in three languages', () {
    final today = DateTime(2026, 12, 13, 8, 30);
    final yesterday = DateTime(2026, 12, 12, 20, 45);
    final older = DateTime(2026, 12, 11, 23, 59);
    expect(text('he', today), 'היום, 08:30');
    expect(text('he', yesterday), 'אתמול, 20:45');
    expect(text('he', older), '11 בדצמ׳ 2026, 23:59');
    expect(text('en', today), 'Today, 08:30');
    expect(text('en', yesterday), 'Yesterday, 20:45');
    expect(text('en', older), 'Dec 11, 2026, 23:59');
    expect(text('ar', today), 'اليوم، 08:30');
    expect(text('ar', yesterday), 'أمس، 20:45');
    expect(text('ar', older), '11 ديسمبر 2026، 23:59');
  });

  test('the day changes at midnight, not after 24 hours', () {
    final late = DateTime(2026, 12, 31, 23, 59);
    expect(text('en', late, DateTime(2026, 12, 31, 23, 59)), 'Today, 23:59');
    expect(text('en', late, DateTime(2027)), 'Yesterday, 23:59');
    expect(text('en', late, DateTime(2027, 1, 2)), 'Dec 31, 2026, 23:59');
    expect(text('en', DateTime(2026, 12, 14)), 'Dec 14, 2026, 00:00');
  });

  test('a time in UTC is shown in the time zone of the phone', () {
    final at = DateTime(2026, 12, 13, 8, 30);
    expect(text('en', at.toUtc()), text('en', at));
  });
}
