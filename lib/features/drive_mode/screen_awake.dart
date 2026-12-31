import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

const _channel = MethodChannel('com.citylensai.app/screen');

/// Keeps the screen on (R-4: with a dark screen the camera stops), or lets the
/// phone turn it off again. Android only for now; on iOS nobody answers (M6).
Future<void> keepScreenOn(bool on) async {
  try {
    await _channel.invokeMethod<void>('keepOn', on);
  } on PlatformException catch (e) {
    debugPrint('Could not keep the screen on: $e');
  } on MissingPluginException {
    debugPrint('This platform cannot keep the screen on yet');
  }
}
