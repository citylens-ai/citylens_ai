import 'package:citylens_ai/l10n/app_localizations.dart';
import 'package:citylens_ai/location/location_service.dart';
import 'package:citylens_ai/location/village.dart';
import 'package:citylens_ai/features/report/location_picker_screen.dart';
import 'package:citylens_ai/theme.dart';
import 'package:citylens_ai/widgets/app_buttons.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import 'fakes/fake_location_service.dart';

/// Hosts a button that opens the picker and keeps what it returned.
class PickerHost extends StatefulWidget {
  const PickerHost({super.key, this.initial});
  final LatLng? initial;

  @override
  State<PickerHost> createState() => PickerHostState();
}

class PickerHostState extends State<PickerHost> {
  LatLng? result;
  bool returned = false;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: ElevatedButton(
        onPressed: () async {
          final picked = await LocationPickerScreen.open(
            context,
            initial: widget.initial,
          );
          setState(() {
            result = picked;
            returned = true;
          });
        },
        child: const Text('open'),
      ),
    ),
  );
}

Future<PickerHostState> openPicker(
  WidgetTester tester, {
  LatLng? initial,
  Locale locale = const Locale('he'),
  double textScale = 1,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: PickerHost(initial: initial),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return tester.state<PickerHostState>(
    find.byType(PickerHost, skipOffstage: false),
  );
}

void main() {
  group('DeviceLocation', () {
    test('accurate up to 50 m', () {
      const point = LatLng(32.7, 35.5);
      expect(
        const DeviceLocation(point, accuracyMeters: 50).isAccurate,
        isTrue,
      );
      expect(
        const DeviceLocation(point, accuracyMeters: 51).isAccurate,
        isFalse,
      );
    });
  });

  group('FakeLocationService', () {
    test('returns the location or throws the failure', () async {
      final service = FakeLocationService();
      expect((await service.currentLocation()).isAccurate, isTrue);
      service.failure = LocationFailure.permissionDeniedForever;
      await expectLater(
        service.currentLocation(),
        throwsA(
          isA<LocationException>().having(
            (e) => e.failure,
            'failure',
            LocationFailure.permissionDeniedForever,
          ),
        ),
      );
      expect(service.calls, 2);
    });
  });

  group('LocationPickerScreen (S-6 sub-screen, FR-6)', () {
    testWidgets('without a location it starts at the village centre', (
      tester,
    ) async {
      final host = await openPicker(tester);
      expect(find.text('בחירת מיקום'), findsOneWidget);
      expect(find.text('© OpenStreetMap contributors'), findsOneWidget);

      await tester.tap(find.text('אישור המיקום'));
      await tester.pumpAndSettle();
      expect(host.returned, isTrue);
      expect(host.result, villageCenter);
    });

    testWidgets('moving the map moves the chosen point', (tester) async {
      const start = LatLng(32.7101, 35.5602);
      final host = await openPicker(tester, initial: start);

      // Drag the map up and to the side: the pin is now over another point.
      await tester.drag(find.byType(FlutterMap), const Offset(-120, -160));
      await tester.pumpAndSettle();
      await tester.tap(find.text('אישור המיקום'));
      await tester.pumpAndSettle();

      final picked = host.result!;
      expect(picked, isNot(start));
      // Dragging the map up shows points further south (and so on).
      expect(picked.latitude, lessThan(start.latitude));
      // At zoom 18 a 200 px drag is far less than 1 km.
      expect(
        const Distance().as(LengthUnit.Meter, start, picked),
        lessThan(1000),
      );
    });

    testWidgets('Back without confirming returns null', (tester) async {
      final host = await openPicker(tester);
      // The system back button (Android back gesture).
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(host.returned, isTrue);
      expect(host.result, isNull);
    });

    for (final locale in const [Locale('he'), Locale('ar'), Locale('en')]) {
      testWidgets('fits at 130% text in ${locale.languageCode}', (
        tester,
      ) async {
        await openPicker(tester, locale: locale, textScale: 1.3);
        expect(tester.takeException(), isNull);
        final button = tester.getSize(find.byType(PrimaryButton));
        expect(button.height, greaterThanOrEqualTo(48));
      });
    }
  });
}
