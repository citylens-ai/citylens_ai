import 'dart:io';

import 'package:citylens_ai/features/report/classification.dart';
import 'package:citylens_ai/features/report/classification_service.dart';
import 'package:citylens_ai/features/report/emulator_classification.dart';
import 'package:citylens_ai/firebase/default_firebase.dart';
import 'package:citylens_ai/firebase/emulator_config.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

/// The only files that may create or fetch a Firebase service directly.
const _approved = {
  'lib/firebase/default_firebase.dart',
  'lib/firebase/emulator_firebase.dart',
};

/// Every way to get a Firebase app or service: `FirebaseAuth.instance`,
/// `FirebaseAI.googleAI(...)`, `Firebase.app()`, and so on.
final _directUse = RegExp(
  r'\bFirebase\w*\s*\.\s*'
  r'(instance|instanceFor|app|apps|initializeApp|googleAI|vertexAI|agentPlatform)\b',
);

/// Direct uses in [source], ignoring comments.
List<String> _directUses(String source) {
  final code = source
      .replaceAll(RegExp(r'/\*.*?\*/', dotAll: true), '')
      .replaceAll(RegExp(r'//.*'), '');
  return [for (final match in _directUse.allMatches(code)) match[0]!];
}

void main() {
  group('no direct use of the default Firebase app', () {
    test('in lib/, outside the approved files', () {
      final found = <String>[];
      for (final file in Directory(
        'lib',
      ).listSync(recursive: true).whereType<File>()) {
        final path = file.path.replaceAll(r'\', '/');
        if (!path.endsWith('.dart') || _approved.contains(path)) continue;
        for (final use in _directUses(file.readAsStringSync())) {
          found.add('$path: $use');
        }
      }
      expect(
        found,
        isEmpty,
        reason:
            'Use lib/firebase/default_firebase.dart instead, so emulator '
            'mode can never reach the real project.',
      );
    });

    test('the search finds real uses and skips comments', () {
      expect(_directUses('final a = FirebaseAuth.instance;'), hasLength(1));
      expect(
        _directUses('FirebaseFirestore\n    .instance.doc()'),
        hasLength(1),
      );
      expect(_directUses('FirebaseAI.googleAI()'), hasLength(1));
      expect(_directUses('FirebaseStorage.instanceFor(app: x)'), hasLength(1));
      expect(_directUses('Firebase.app()'), hasLength(1));
      expect(_directUses('/// FirebaseAuth.instance'), isEmpty);
      // The approved file is really where the uses are.
      final approved = File(_approved.first).readAsStringSync();
      expect(_directUses(approved), hasLength(5));
    });
  });

  group('emulator mode', () {
    test('is off without the flag', () {
      expect(useFirebaseEmulator, isFalse);
      expect(() => refuseInEmulatorMode('x'), returnsNormally);
    });

    test('refuses every service of the default app', () {
      expect(
        () => refuseInEmulatorMode('FirebaseAuth', emulatorMode: true),
        throwsStateError,
      );
      // Each function of default_firebase.dart asks before it touches
      // Firebase.
      final source = File(_approved.first).readAsStringSync();
      expect(
        RegExp(
          r"^  refuseInEmulatorMode\('",
          multiLine: true,
        ).allMatches(source),
        hasLength(5),
      );
    });

    test('uses a demo project, not the real one', () {
      expect(emulatorProjectId, startsWith('demo-'));
      expect(emulatorOptions.projectId, emulatorProjectId);
    });

    test('accepts only local addresses', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      expect(emulatorHost(override: ''), '10.0.2.2');
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      expect(emulatorHost(override: ''), '127.0.0.1');
      debugDefaultTargetPlatformOverride = null;
      expect(emulatorHost(override: '127.0.0.1'), '127.0.0.1');
      expect(
        () => emulatorHost(override: 'firestore.googleapis.com'),
        throwsArgumentError,
      );
    });

    test(
      'the fake AI answer is valid and labelled in every language',
      () async {
        final outcome = await GeminiClassificationService(
          modelCall: fakeEmulatorModelCall,
        ).classify(Uint8List(0));
        final suggestion = outcome as ClassificationSuggestion;
        expect(suggestion.level, SuggestionLevel.confident);
        for (final language in ['he', 'ar', 'en']) {
          expect(suggestion.descriptionFor(language), startsWith(fakeAiLabel));
        }
      },
    );
  });
}
