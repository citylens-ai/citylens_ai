// FR-14: "Navigate to task" opens a navigation app; without one, the
// coordinates are shown with a "Copy" action.
import 'package:citylens_ai/l10n/app_localizations.dart';
import 'package:citylens_ai/features/close_task/navigation_launcher.dart';
import 'package:citylens_ai/features/close_task/navigate_button.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _pump(WidgetTester tester, OpenNavigation open) =>
    tester.pumpWidget(
      MaterialApp(
        locale: const Locale('he'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Center(
            child: NavigateButton(lat: 32.7101, lng: 35.5602, open: open),
          ),
        ),
      ),
    );

void main() {
  test('coordinatesText has 6 decimals, lat first', () {
    expect(coordinatesText(32.71, 35.5602), '32.710000, 35.560200');
  });

  testWidgets('opens navigation at the task location', (tester) async {
    final calls = <(double, double)>[];
    await _pump(tester, (lat, lng) async {
      calls.add((lat, lng));
      return true;
    });

    await tester.tap(find.text('נווט למשימה'));
    await tester.pumpAndSettle();

    expect(calls, [(32.7101, 35.5602)]);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('no navigation app: shows the coordinates, Copy copies them', (
    tester,
  ) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await _pump(tester, (lat, lng) async => false);

    await tester.tap(find.text('נווט למשימה'));
    await tester.pumpAndSettle();

    expect(find.textContaining('32.710100, 35.560200'), findsOneWidget);
    await tester.tap(find.text('העתק'));
    await tester.pumpAndSettle();
    expect(copied, '32.710100, 35.560200');
  });
}
