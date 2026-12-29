import 'dart:async';

import 'package:camera_platform_interface/camera_platform_interface.dart';
import 'package:citylens_ai/l10n/app_localizations.dart';
import 'package:citylens_ai/features/close_task/after_photo_camera_screen.dart';
import 'package:citylens_ai/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

// "Camera opens twice" on S-5: the permission dialog makes the app inactive
// and resumed while the first camera start is still waiting, and the resume
// must not start the camera a second time.

const _previewKey = Key('preview');

/// A camera plugin in memory. [availableCameras] waits for [permission],
/// like the real plugin waits while the permission dialog is open.
class FakeCameraPlatform extends CameraPlatform {
  final permission = Completer<void>();
  int createCount = 0;
  final _initialized = StreamController<CameraInitializedEvent>.broadcast();

  @override
  Future<List<CameraDescription>> availableCameras() async {
    await permission.future;
    return const [
      CameraDescription(
        name: 'back',
        lensDirection: CameraLensDirection.back,
        sensorOrientation: 90,
      ),
    ];
  }

  @override
  Future<int> createCameraWithSettings(
    CameraDescription cameraDescription,
    MediaSettings? mediaSettings,
  ) async => ++createCount;

  @override
  Stream<CameraInitializedEvent> onCameraInitialized(int cameraId) =>
      _initialized.stream.where((e) => e.cameraId == cameraId);

  /// Open and silent, like a camera with no error.
  @override
  Stream<CameraErrorEvent> onCameraError(int cameraId) => _errors.stream;

  final _errors = StreamController<CameraErrorEvent>.broadcast();

  @override
  Stream<DeviceOrientationChangedEvent> onDeviceOrientationChanged() =>
      const Stream.empty();

  @override
  Future<void> initializeCamera(
    int cameraId, {
    ImageFormatGroup imageFormatGroup = ImageFormatGroup.unknown,
  }) async {
    // Sent after the caller starts listening, like the native side does.
    scheduleMicrotask(
      () => _initialized.add(
        CameraInitializedEvent(
          cameraId,
          1280,
          720,
          ExposureMode.auto,
          false,
          FocusMode.auto,
          false,
        ),
      ),
    );
  }

  @override
  Widget buildPreview(int cameraId) =>
      const ColoredBox(key: _previewKey, color: Colors.blue);

  @override
  Future<void> dispose(int cameraId) async {}
}

void main() {
  testWidgets('the permission dialog does not open the camera twice', (
    tester,
  ) async {
    // Made inside the test, so its futures run in the test's fake time.
    final realPlatform = CameraPlatform.instance;
    final camera = FakeCameraPlatform();
    CameraPlatform.instance = camera;
    addTearDown(() => CameraPlatform.instance = realPlatform);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        locale: const Locale('he'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: const AfterPhotoCameraScreen(),
      ),
    );

    // The permission dialog: inactive, then resumed, while the first start
    // is still waiting for the camera list.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();

    // The user allowed the camera.
    camera.permission.complete();
    await tester.pumpAndSettle();

    expect(camera.createCount, 1);
    expect(tester.takeException(), isNull);
    expect(find.byKey(_previewKey), findsOneWidget);
  });
}
