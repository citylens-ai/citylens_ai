import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Measuring pixels runs real async work, and then the map also looks for a
/// folder to cache its tiles in. Call it in setUpAll of every test file that
/// measures a screen with a map; without it such a test fails now and then.
void mockMapCache() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final cache = Directory.systemTemp.createTempSync('citylens_test');
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (_) async => cache.path,
      );
}
