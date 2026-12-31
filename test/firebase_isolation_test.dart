import 'dart:io';

import 'package:citylens_ai/features/report/classification.dart';
import 'package:citylens_ai/features/report/classification_service.dart';
import 'package:citylens_ai/features/report/emulator_classification.dart';
import 'package:citylens_ai/firebase/default_firebase.dart';
import 'package:citylens_ai/firebase/emulator_config.dart';
import 'package:citylens_ai/widgets/startup_error_screen.dart';
import 'package:flutter/widgets.dart';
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

/// The same with Dart's dot shorthand, where the class name is left out:
/// `firestore ?? .instance`. The type comes from the context, so this works
/// even in a file that does not import Firebase; that is why every file is
/// checked. A dot that continues an expression (`WidgetsBinding.instance`,
/// `x?.instance`, `call().instance`) or a cascade is not a shorthand.
final _shorthand = RegExp(
  r'(?:(?<=\?\?|=>)|(?<![\w)\]>}?!.]))'
  r'\.(instance|instanceFor|googleAI|vertexAI|agentPlatform)\b',
);

/// A name at the end of the text, for a chain that continues on a new line.
final _nameAtEnd = RegExp(r'(\w+)\s+$');
const _keywords = {'return', 'await', 'yield', 'else', 'case', 'in'};

/// Direct uses in [source], ignoring comments.
List<String> _directUses(String source) {
  final code = source
      .replaceAll(RegExp(r'/\*.*?\*/', dotAll: true), '')
      // Not the "//" of a URL in a string.
      .replaceAll(RegExp(r'(?<!:)//.*'), '');
  return [
    for (final match in _directUse.allMatches(code)) match[0]!,
    for (final match in _shorthand.allMatches(code))
      if (!_continuesName(code.substring(0, match.start))) match[0]!,
  ];
}

bool _continuesName(String before) {
  final name = _nameAtEnd.firstMatch(before)?[1];
  return name != null && !_keywords.contains(name);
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
    });

    test('the search finds dot shorthands', () {
      for (final source in [
        '_db = firestore ?? .instance;',
        '_db = firestore ??.instance;',
        'final FirebaseAuth auth = .instance;',
        'FirebaseAuthRepository(auth: .instance)',
        'FirebaseAuth get auth => .instance;',
        'return .instance;',
        'x = isTest ? fake : .instance;',
        'x = isReal ? .instance : fake;',
        'final FirebaseFirestore db = .instanceFor(app: app);',
        'final FirebaseAI ai =\n    .googleAI(app: app);',
      ]) {
        expect(_directUses(source), hasLength(1), reason: source);
      }
    });

    test('the search allows normal uses that are not Firebase', () {
      for (final source in [
        'WidgetsBinding.instance.addObserver(this);',
        'WidgetsBinding\n    .instance\n    .addObserver(this);',
        'final a = service?.instance;',
        'final a = service!.instance;',
        'final a = find().instance;',
        'final a = Registry<int>.instance;',
        'service..instance = a;',
        'final instance = 1; use(instance);',
        '// firestore ?? .instance',
        'final edge = EdgeInsets.all(8);',
      ]) {
        expect(_directUses(source), isEmpty, reason: source);
      }
    });

    // Exact lists: a new use in an approved file needs a look here too.
    test('the approved files have only the expected uses', () {
      expect(
        _directUses(
          File('lib/firebase/default_firebase.dart').readAsStringSync(),
        ),
        unorderedEquals([
          'Firebase.initializeApp',
          'FirebaseAuth.instance',
          // SF-21: a second app of the same project, for a new worker.
          'Firebase.initializeApp',
          'FirebaseAuth.instanceFor',
          'FirebaseFirestore.instance',
          'FirebaseAppCheck.instance',
          'FirebaseAI.googleAI',
        ]),
      );

      final emulator = File('lib/firebase/emulator_firebase.dart')
          .readAsStringSync();
      expect(
        _directUses(emulator),
        unorderedEquals([
          'Firebase.initializeApp',
          'FirebaseAuth.instanceFor',
          'FirebaseFirestore.instanceFor',
          // SF-21: a second app of the emulator, for a new worker.
          'Firebase.initializeApp',
          'FirebaseAuth.instanceFor',
        ]),
      );
      // The second one is also only the emulator.
      expect('options: emulatorOptions'.allMatches(emulator), hasLength(2));
      expect('.useAuthEmulator('.allMatches(emulator), hasLength(2));
      // Always the named emulator app, never the default one.
      expect(emulator, contains('name: emulatorAppName'));
      expect('instanceFor(app: app)'.allMatches(emulator), hasLength(3));
    });
  });

  group('emulator mode', () {
    test('is off without the flag', () {
      expect(useFirebaseEmulator, isFalse);
      expect(() => refuseInEmulatorMode('x'), returnsNormally);
    });

    test('the flag stops a release or profile build', () {
      expect(
        emulatorFlagProblem(flag: true, isDebug: false),
        contains('only in debug builds'),
      );
      expect(emulatorFlagProblem(flag: true, isDebug: true), isNull);
      expect(emulatorFlagProblem(flag: false, isDebug: false), isNull);
      expect(emulatorFlagProblem(flag: false, isDebug: true), isNull);
      // This test run has no flag.
      expect(emulatorFlagProblem(), isNull);
    });

    test('the flag is checked before Firebase starts', () {
      final main = File('lib/main.dart').readAsStringSync();
      final check = main.indexOf('emulatorFlagProblem()');
      expect(check, isPositive);
      expect(check, lessThan(main.indexOf('connectToEmulators()')));
      expect(check, lessThan(main.indexOf('initializeDefaultFirebase()')));
    });

    testWidgets('the message is shown, also on a small screen', (tester) async {
      tester.view.physicalSize = const Size(320, 480);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final problem = emulatorFlagProblem(flag: true, isDebug: false)!;
      await tester.pumpWidget(StartupErrorScreen(message: problem));
      expect(find.text(problem), findsOneWidget);
      expect(tester.takeException(), isNull);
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
        hasLength(6),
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
