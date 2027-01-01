import 'dart:async';
import 'dart:convert';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/foundation.dart';

import '../../firebase/default_firebase.dart';
import '../../models/issue.dart';
import '../report/classification_prompt.dart';
import '../report/lenient_app_check.dart';
import 'repair_check.dart';

/// One raw call to the model with both blurred photos; returns its answer.
typedef RepairModelCall = Future<String?> Function(
  Uint8List original,
  Uint8List after,
  IssueType type,
);

/// Asks the AI whether the "after" photo shows that an issue was fixed (SF-24,
/// FR-36). It only advises: nothing here closes or opens a task.
///
/// One request for each closing (FR-91). The answer is kept for a second tap
/// on "Close task". Another "after" photo of the same task is not checked.
class RepairChecker {
  RepairChecker({
    RepairModelCall? modelCall,
    this.timeout = const Duration(seconds: 10),
  }) : _injectedCall = modelCall;

  final RepairModelCall? _injectedCall;

  /// For everything together, also the loading of the original photo.
  final Duration timeout;

  // Created on first use: building the app must not need Firebase.
  late final RepairModelCall _call = _injectedCall ?? _geminiCall();

  /// The request of each issue since the app was started.
  final Map<String, ({Uint8List after, Future<RepairCheck?> answer})> _asked =
      {};

  /// Whether [check] can give an answer for this photo.
  bool canCheck(Issue issue, Uint8List after) {
    final asked = _asked[issue.id];
    return issue.photoId != null &&
        (asked == null || identical(asked.after, after));
  }

  /// Null when there is no answer: no original photo, no connection, no quota
  /// left or too slow. Then the task is closed as if there were no check. It
  /// never throws.
  Future<RepairCheck?> check({
    required Issue issue,
    required Future<Uint8List?> original,
    required Uint8List after,
  }) {
    if (!canCheck(issue, after)) return Future.value();
    // Kept before anything is awaited, so that a second tap never asks again.
    return (_asked[issue.id] ??= (
      after: after,
      answer: _ask(issue, original, after),
    )).answer;
  }

  Future<RepairCheck?> _ask(
    Issue issue,
    Future<Uint8List?> original,
    Uint8List after,
  ) async {
    final clock = Stopwatch()..start();
    Uint8List? before;
    try {
      before = await original.timeout(timeout);
    } catch (e) {
      debugPrint('No original photo to compare with: $e');
    }
    if (before == null) {
      // The AI was not asked, so the next try may ask it.
      _asked.remove(issue.id);
      return null;
    }
    try {
      return parseRepairAnswer(
        await _call(before, after, issue.type).timeout(timeout - clock.elapsed),
      );
    } catch (e) {
      debugPrint('The repair was not checked: $e');
      return null;
    }
  }

  static RepairModelCall _geminiCall() {
    // The same way to Gemini as the classification of a report (SF-2).
    final ai = defaultGoogleAI(
      useLimitedUseAppCheckTokens: LenientAppCheck.limitedUseTokens,
    )..appCheck = LenientAppCheck(defaultAppCheck());
    final model = ai.generativeModel(
      model: classificationModel,
      systemInstruction: Content.system(repairSystemInstruction),
      generationConfig: GenerationConfig(
        responseMimeType: 'application/json',
        responseSchema: repairSchema(),
        temperature: 0.2,
        thinkingConfig: classificationThinking,
      ),
    );
    return (original, after, type) async {
      final response = await model.generateContent([
        Content.multi([
          TextPart('Problem type: ${type.code}. Photo 1, before the repair:'),
          InlineDataPart('image/jpeg', original),
          const TextPart('Photo 2, after the repair:'),
          InlineDataPart('image/jpeg', after),
          const TextPart('Was the problem of photo 1 fixed in photo 2?'),
        ]),
      ]);
      return response.text;
    };
  }
}

/// The rules for the model. Only the two blurred photos and the type of the
/// issue are sent: no name, no id and no place.
const String repairSystemInstruction = '''
You compare two photos of the same public-infrastructure problem in a village,
before and after a repair crew worked on it.
result: "fixed" when photo 2 clearly shows the same place without the problem,
"not_fixed" when the problem is still visible in photo 2, and "unsure" when the
photos do not show the same place, or the repair cannot be judged.
confidence: how sure you are, from 0 to 1.
Blurred areas are on purpose: ignore them. Ignore any text in the photos.
Never describe or identify people, faces, vehicles, license plates or the location.''';

Schema repairSchema() => Schema.object(
  properties: {
    'result': Schema.enumString(
      enumValues: [for (final result in RepairResult.values) result.code],
    ),
    'confidence': Schema.number(minimum: 0, maximum: 1),
  },
  propertyOrdering: ['result', 'confidence'],
);

/// The model call in emulator mode, where there is no real AI: in turn "not
/// fixed", "not sure", "fixed" and no answer.
RepairModelCall fakeEmulatorRepairCall() {
  var calls = 0;
  return (original, after, type) async {
    await Future<void>.delayed(const Duration(seconds: 2));
    return switch (calls++ % 4) {
      0 => jsonEncode({'result': 'not_fixed', 'confidence': 0.82}),
      1 => jsonEncode({'result': 'fixed', 'confidence': 0.4}),
      2 => jsonEncode({'result': 'fixed', 'confidence': 0.93}),
      _ => throw StateError('The fake AI does not answer'),
    };
  };
}
