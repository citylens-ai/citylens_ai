import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:citylens_ai/features/report/classification.dart';
import 'package:citylens_ai/features/report/classification_prompt.dart';
import 'package:citylens_ai/features/report/classification_service.dart';
import 'package:citylens_ai/models/issue.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes/fake_classification_service.dart';

/// A valid AI answer; [changes] overrides or removes (null) fields.
String answer([Map<String, Object?> changes = const {}]) {
  final json = <String, Object?>{
    'issueFound': true,
    'type': 'broken_light',
    'severity': 4,
    'confidence': 0.86,
    'descriptionHe': 'פנס רחוב שבור ליד צומת',
    'descriptionAr': 'ar text',
    'descriptionEn': 'Broken street light near the junction',
  };
  changes.forEach((key, value) {
    if (value == null) {
      json.remove(key);
    } else {
      json[key] = value;
    }
  });
  return jsonEncode(json);
}

final photo = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xD9]);

void main() {
  group('parseClassification', () {
    test('a valid answer becomes a suggestion', () {
      final outcome = parseClassification(answer());
      expect(outcome, isA<ClassificationSuggestion>());
      final s = outcome! as ClassificationSuggestion;
      expect(s.type, IssueType.brokenLight);
      expect(s.severity, 4);
      expect(s.confidence, 0.86);
      expect(s.descriptionFor('he'), 'פנס רחוב שבור ליד צומת');
      expect(s.descriptionFor('ar'), 'ar text');
      expect(s.descriptionFor('en'), 'Broken street light near the junction');
      expect(s.classificationPending, isFalse);
    });

    test('confidence levels follow PRD section 11 (0.75 and 0.5)', () {
      SuggestionLevel level(double c) =>
          (parseClassification(answer({'confidence': c}))!
                  as ClassificationSuggestion)
              .level;
      expect(level(0.75), SuggestionLevel.confident);
      expect(level(0.74), SuggestionLevel.unsure);
      expect(level(0.5), SuggestionLevel.unsure);
      expect(level(0.49), SuggestionLevel.manual);
      expect(level(0), SuggestionLevel.manual);
    });

    test('"no issue found" is pending classification', () {
      final outcome = parseClassification('{"issueFound": false}');
      expect(outcome, isA<NoIssueFound>());
      expect(outcome!.classificationPending, isTrue);
    });

    test('invalid answers return null', () {
      final invalid = {
        'not JSON': 'sorry, I cannot help',
        'a list': '[1, 2]',
        'no issueFound': answer({'issueFound': null}),
        'issueFound as text': answer({'issueFound': 'yes'}),
        'type outside the list': answer({'type': 'flood'}),
        'camelCase type': answer({'type': 'brokenLight'}),
        'severity 0': answer({'severity': 0}),
        'severity 6': answer({'severity': 6}),
        'severity 2.5': answer({'severity': 2.5}),
        'confidence 1.2': answer({'confidence': 1.2}),
        'confidence as text': answer({'confidence': 'high'}),
        'empty Hebrew': answer({'descriptionHe': '  '}),
        'no Arabic': answer({'descriptionAr': null}),
      };
      invalid.forEach((name, text) {
        expect(parseClassification(text), isNull, reason: name);
      });
    });

    test('accepts 4.0 as severity, and a missing or empty English text', () {
      final s =
          parseClassification(answer({'severity': 4.0, 'descriptionEn': ''}))!
              as ClassificationSuggestion;
      expect(s.severity, 4);
      expect(s.descriptionEn, isNull);
      expect(s.descriptionFor('en'), s.descriptionHe);
      expect(parseClassification(answer({'descriptionEn': null})), isNotNull);
    });

    test('long descriptions are shortened to 120 characters', () {
      final long = 'word ' * 60; // 300 characters
      final s =
          parseClassification(answer({'descriptionHe': long}))!
              as ClassificationSuggestion;
      expect(s.descriptionHe.length, lessThanOrEqualTo(120));
      expect(s.descriptionHe, endsWith('…'));
      expect(shortenDescription('short'), 'short');
    });

    test('a JSON code block is accepted', () {
      final fenced = '```json\n${answer()}\n```';
      expect(parseClassification(fenced), isA<ClassificationSuggestion>());
    });
  });

  group('prompt and schema', () {
    test('the schema uses the closed type list and the PRD fields', () {
      final schema = classificationSchema().toJson();
      final properties = schema['properties'] as Map<String, Object?>;
      expect(properties.keys, [
        'issueFound',
        'type',
        'severity',
        'confidence',
        'descriptionHe',
        'descriptionAr',
        'descriptionEn',
      ]);
      expect((properties['type'] as Map)['enum'], [
        for (final t in IssueType.values) t.code,
      ]);
      expect(schema['required'], isNot(contains('descriptionEn')));
      expect(schema['required'], contains('issueFound'));
    });

    test('the instruction names every type and forbids identifying people', () {
      for (final type in IssueType.values) {
        expect(classificationSystemInstruction, contains(type.code));
      }
      expect(classificationSystemInstruction, contains('120 characters'));
      expect(classificationSystemInstruction, contains('license plates'));
    });
  });

  group('GeminiClassificationService (with a fake model call)', () {
    test('one valid answer: one call', () async {
      var calls = 0;
      final service = GeminiClassificationService(
        modelCall: (_) async {
          calls++;
          return answer();
        },
      );
      expect(await service.classify(photo), isA<ClassificationSuggestion>());
      expect(calls, 1);
    });

    test('an invalid first answer is retried once', () async {
      final answers = ['not json', answer()];
      var calls = 0;
      final service = GeminiClassificationService(
        modelCall: (_) async => answers[calls++],
      );
      expect(await service.classify(photo), isA<ClassificationSuggestion>());
      expect(calls, 2);
    });

    test('two invalid answers count as "no issue found"', () async {
      var calls = 0;
      final service = GeminiClassificationService(
        modelCall: (_) async {
          calls++;
          return '{"type": "flood"}';
        },
      );
      final outcome = await service.classify(photo);
      expect(outcome, isA<NoIssueFound>());
      expect((outcome as NoIssueFound).invalidAnswer, isTrue);
      expect(calls, 2, reason: 'never more than 2 calls (PRD section 11)');
    });

    test('an error is retried once, then the service is unavailable', () async {
      var calls = 0;
      final service = GeminiClassificationService(
        modelCall: (_) async {
          calls++;
          throw StateError('App Check token rejected');
        },
      );
      final outcome = await service.classify(photo);
      expect(outcome, isA<ClassificationUnavailable>());
      expect(
        (outcome as ClassificationUnavailable).reason,
        UnavailableReason.error,
      );
      expect(outcome.classificationPending, isTrue);
      expect(calls, 2);
    });

    test('no answer in time: unavailable (timeout), no second call', () async {
      var calls = 0;
      final service = GeminiClassificationService(
        totalTimeout: const Duration(milliseconds: 100),
        retryWithin: const Duration(milliseconds: 50),
        modelCall: (_) {
          calls++;
          return Completer<String?>().future; // never answers
        },
      );
      final outcome = await service.classify(photo);
      expect(outcome, isA<ClassificationUnavailable>());
      expect(
        (outcome as ClassificationUnavailable).reason,
        UnavailableReason.timeout,
      );
      expect(calls, 1);
    });

    test('a slow invalid answer is not retried (too late)', () async {
      var calls = 0;
      final service = GeminiClassificationService(
        totalTimeout: const Duration(seconds: 2),
        retryWithin: const Duration(milliseconds: 50),
        modelCall: (_) async {
          calls++;
          await Future<void>.delayed(const Duration(milliseconds: 120));
          return 'not json';
        },
      );
      expect(await service.classify(photo), isA<NoIssueFound>());
      expect(calls, 1);
    });

    test('creating the service does not need Firebase', () {
      // The real model is created on the first classify call only.
      expect(GeminiClassificationService.new, returnsNormally);
    });
  });

  group('FakeClassificationService', () {
    test('returns its outcome and records the photo', () async {
      final fake = FakeClassificationService();
      expect(
        await fake.classify(photo),
        FakeClassificationService.confidentBrokenLight,
      );
      fake.outcome = const ClassificationUnavailable(UnavailableReason.timeout);
      expect(await fake.classify(photo), isA<ClassificationUnavailable>());
      expect(fake.photos, hasLength(2));
    });
  });
}
