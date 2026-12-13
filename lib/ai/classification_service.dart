import 'dart:async';
import 'dart:typed_data';

import 'package:firebase_ai/firebase_ai.dart';

import 'classification.dart';
import 'classification_prompt.dart';

/// Classifies a blurred report photo (SF-2, FR-5). Interface with a Gemini
/// implementation and a fake for tests (same pattern as AuthRepository).
abstract class ClassificationService {
  /// Never throws: every problem becomes a [ClassificationOutcome]
  /// (no issue found, or AI unavailable), so S-6 always has a next step.
  /// [jpeg] must already be processed by the PhotoProcessor (FR-23).
  Future<ClassificationOutcome> classify(Uint8List jpeg);
}

/// One raw call to the model: returns the answer text (or null).
typedef ModelCall = Future<String?> Function(Uint8List jpeg);

/// [ClassificationService] with Gemini through Firebase AI Logic
/// (Gemini Developer API, free tier). The API key stays on Firebase's
/// servers; requests carry the App Check token and, when someone is
/// signed in, the Firebase Auth ID token (the SDK adds both).
///
/// At most 2 calls per photo (PRD section 11): a second call only when the
/// first answer was invalid or failed, and only within [retryWithin].
/// Everything together takes at most [totalTimeout] (US-1: 10 seconds).
class GeminiClassificationService implements ClassificationService {
  GeminiClassificationService({
    ModelCall? modelCall,
    this.totalTimeout = const Duration(seconds: 10),
    this.retryWithin = const Duration(seconds: 5),
  }) : _injectedCall = modelCall;

  final Duration totalTimeout;
  final Duration retryWithin;

  /// A test double for the model call; null in the app.
  final ModelCall? _injectedCall;

  // The real call is created on first use, not in the constructor: building
  // the app (and widget tests) must not need Firebase.
  late final ModelCall _call = _injectedCall ?? _geminiCall();

  @override
  Future<ClassificationOutcome> classify(Uint8List jpeg) async {
    final clock = Stopwatch()..start();
    for (var attempt = 1; attempt <= 2; attempt++) {
      final remaining = totalTimeout - clock.elapsed;
      if (remaining <= Duration.zero) {
        return const ClassificationUnavailable(UnavailableReason.timeout);
      }
      // A second call only after a quick first one.
      bool mayRetry() => attempt == 1 && clock.elapsed < retryWithin;

      final String? text;
      try {
        text = await _call(jpeg).timeout(remaining);
      } on TimeoutException catch (e) {
        return ClassificationUnavailable(UnavailableReason.timeout, e);
      } catch (e) {
        if (mayRetry()) continue;
        return ClassificationUnavailable(UnavailableReason.error, e);
      }

      final outcome = text == null ? null : parseClassification(text);
      if (outcome != null) return outcome;
      if (!mayRetry()) break;
    }
    // Invalid answers count as "no issue found" (PRD section 11).
    return const NoIssueFound(invalidAnswer: true);
  }

  static ModelCall _geminiCall() {
    final model = FirebaseAI.googleAI().generativeModel(
      model: classificationModel,
      systemInstruction: Content.system(classificationSystemInstruction),
      generationConfig: GenerationConfig(
        responseMimeType: 'application/json',
        responseSchema: classificationSchema(),
        // Low temperature: the same photo should get the same answer.
        temperature: 0.2,
      ),
    );
    return (jpeg) async {
      final response = await model.generateContent([
        Content.multi([
          TextPart(classificationUserPrompt),
          InlineDataPart('image/jpeg', jpeg),
        ]),
      ]);
      return response.text;
    };
  }
}
