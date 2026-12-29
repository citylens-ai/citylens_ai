import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../theme.dart';
import 'ghost_camera_view.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/message_card.dart';
import '../../widgets/plain_header.dart';

/// Camera for the "after" photo of a task (SF-5, FR-21).
///
/// Pops with the captured [XFile], or with null when the user goes back.
/// The saved photo is the camera image only.
class AfterPhotoCameraScreen extends StatefulWidget {
  const AfterPhotoCameraScreen({super.key, this.original});

  /// The photo of the first report (for the ghost overlay, FR-45).
  final Uint8List? original;

  @override
  State<AfterPhotoCameraScreen> createState() => _AfterPhotoCameraScreenState();
}

enum _CameraProblem { none, noPermission, failed }

class _AfterPhotoCameraScreenState extends State<AfterPhotoCameraScreen>
    with WidgetsBindingObserver {
  CameraController? _controller;
  _CameraProblem _problem = _CameraProblem.none;
  bool _capturing = false;

  /// The camera start that is running now, or null.
  Future<void>? _starting;

  @override
  void initState() {
    super.initState();
    // To release the camera when the app goes to the background.
    WidgetsBinding.instance.addObserver(this);
    _start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  /// The camera belongs to the whole phone: other apps cannot use it while
  /// we hold it, so we release it in the background and open it again on
  /// return (as the camera package documentation recommends).
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _controller;
    if (state == AppLifecycleState.inactive) {
      _controller = null;
      controller?.dispose();
    } else if (state == AppLifecycleState.resumed && controller == null) {
      _start();
    }
  }

  /// Opens the camera, at most once at a time.
  ///
  /// The permission dialog makes the app inactive and then resumed while
  /// the first start is still waiting, so [didChangeAppLifecycleState] sees
  /// no controller yet and asks again. A second start then ran in parallel
  /// and crashed ("camera opens twice"). Now it joins the running one.
  Future<void> _start() =>
      _starting ??= _open().whenComplete(() => _starting = null);

  Future<void> _open() async {
    setState(() => _problem = _CameraProblem.none);
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) throw CameraException('noCamera', null);
      // The back camera, if the phone has one.
      final camera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      // High resolution (720p-1080p) helps face detection; the shared photo
      // processing then resizes and compresses it (FR-23).
      final controller = CameraController(
        camera,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() => _controller = controller);
    } on CameraException catch (e) {
      if (!mounted) return;
      setState(() {
        _problem = e.code.startsWith('CameraAccess')
            ? _CameraProblem.noPermission
            : _CameraProblem.failed;
      });
    }
  }

  Future<void> _capture() async {
    final controller = _controller;
    if (controller == null || _capturing) return;
    setState(() => _capturing = true);
    try {
      final file = await controller.takePicture();
      if (mounted) Navigator.pop(context, file);
    } on CameraException {
      if (mounted) setState(() => _problem = _CameraProblem.failed);
    } finally {
      if (mounted) setState(() => _capturing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final controller = _controller;

    final Widget body = switch (_problem) {
      _CameraProblem.noPermission => _Message(
        icon: Icons.no_photography_outlined,
        text: l10n.cameraPermissionDenied,
      ),
      _CameraProblem.failed => _Message(
        icon: Icons.no_photography_outlined,
        text: l10n.cameraFailed,
        action: SecondaryButton(label: l10n.tryAgain, onPressed: _start),
      ),
      _CameraProblem.none
          when controller == null || !controller.value.isInitialized =>
        const Center(child: CircularProgressIndicator()),
      // The original photo as a ghost over the preview (FR-45).
      _CameraProblem.none => GhostCameraView(
        preview: CameraPreview(controller!),
        original: widget.original,
      ),
    };

    // Always dark, in both modes: a light screen makes the preview hard to see.
    final dark = buildDarkTheme();
    return Theme(
      data: dark,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Column(
          children: [
            PlainHeader(
              title: l10n.afterPhotoCameraTitle,
              leading: const BackButton(),
              actions: const [],
            ),
            Expanded(child: body),
          ],
        ),
        // Without a camera there is nothing to press.
        bottomNavigationBar: _problem != _CameraProblem.none
            ? null
            : SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Center(
                    heightFactor: 1,
                    // A large round shutter button (touch target 72 x 72).
                    child: SizedBox.square(
                      dimension: 72,
                      child: FloatingActionButton.large(
                        heroTag: null,
                        shape: const CircleBorder(),
                        // Light on the black screen, so it is easy to find.
                        backgroundColor: dark.colorScheme.primary,
                        foregroundColor: dark.colorScheme.onPrimary,
                        tooltip: l10n.capturePhoto,
                        onPressed: controller != null && !_capturing
                            ? _capture
                            : null,
                        child: _capturing
                            ? CircularProgressIndicator(
                                color: dark.colorScheme.onPrimary,
                              )
                            : const Icon(Icons.camera_alt),
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.text, this.action});

  final IconData icon;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: MessageCard(icon: icon, title: text, action: action),
    ),
  );
}
