import 'dart:async';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/foundation.dart';

import '../../firebase/default_firebase.dart';
import 'classification.dart';
import 'classification_prompt.dart';
import 'lenient_app_check.dart';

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
/// servers; requests carry the Firebase Auth ID token of the signed-in
/// user (AI Logic answers only signed-in users). In Sprint 01 they carry no
/// App Check token (see LenientAppCheck).
///
/// At most 2 calls per photo (PRD section 11): a second call only when the
/// first answer was invalid or failed, and only within [retryWithin].
/// Everything together takes at most [totalTimeout] (US-1: 10 seconds).
class GeminiClassificationService implements ClassificationService {
  GeminiClassificationService({
    ModelCall? modelCall,
    this.totalTimeout = const Duration(seconds: 10),
    this.retryWithin = const Duration(seconds: 5),
    this.maxCalls = 2,
  }) : _injectedCall = modelCall;

  final Duration totalTimeout;
  final Duration retryWithin;

  /// Calls per photo. Drive mode makes only one (PRD section 11).
  final int maxCalls;

  /// A test double for the model call; null in the app.
  final ModelCall? _injectedCall;

  // The real call is created on first use, not in the constructor: building
  // the app (and widget tests) must not need Firebase.
  late final ModelCall _call = _injectedCall ?? _geminiCall();

  @override
  Future<ClassificationOutcome> classify(Uint8List jpeg) async {
    final clock = Stopwatch()..start();
    try {
      return await _classify(jpeg, clock);
    } finally {
      _debugLog('total ${clock.elapsed}');
    }
  }

  Future<ClassificationOutcome> _classify(
    Uint8List jpeg,
    Stopwatch clock,
  ) async {
    for (var attempt = 1; attempt <= maxCalls; attempt++) {
      final remaining = totalTimeout - clock.elapsed;
      if (remaining <= Duration.zero) {
        return const ClassificationUnavailable(UnavailableReason.timeout);
      }
      // A second call only after a quick first one.
      bool mayRetry() => attempt < maxCalls && clock.elapsed < retryWithin;

      final String? text;
      try {
        text = await _call(jpeg).timeout(remaining);
      } on TimeoutException catch (e) {
        _debugLog('attempt $attempt timed out after ${clock.elapsed}');
        return ClassificationUnavailable(UnavailableReason.timeout, e);
      } on QuotaExceeded catch (e) {
        _debugLog('attempt $attempt: no quota left');
        return ClassificationUnavailable(UnavailableReason.quota, e);
      } catch (e) {
        _debugLog('attempt $attempt failed: ${e.runtimeType}: $e');
        if (mayRetry()) continue;
        return ClassificationUnavailable(UnavailableReason.error, e);
      }

      final outcome = text == null ? null : parseClassification(text);
      if (outcome != null) return outcome;
      _debugLog('attempt $attempt gave an invalid answer: $text');
      if (!mayRetry()) break;
    }
    // Invalid answers count as "no issue found" (PRD section 11).
    return const NoIssueFound(invalidAnswer: true);
  }

  /// Debug builds only: the reason a call failed, so problems on a real
  /// phone show in the log. Never logs the photo or any token.
  static void _debugLog(String message) {
    if (kDebugMode) debugPrint('Classification: $message');
  }

  static ModelCall _geminiCall() {
    // A failing App Check token must not block the call (Sprint 01: App
    // Check is not enforced for AI Logic). See LenientAppCheck.
    final ai = defaultGoogleAI(
      // Explicit (it is also the default): only getToken() is lenient.
      useLimitedUseAppCheckTokens: LenientAppCheck.limitedUseTokens,
    )..appCheck = LenientAppCheck(defaultAppCheck());
    final model = ai.generativeModel(
      model: classificationModel,
      systemInstruction: Content.system(classificationSystemInstruction),
      generationConfig: GenerationConfig(
        responseMimeType: 'application/json',
        responseSchema: classificationSchema(),
        // Low temperature: the same photo should get the same answer.
        temperature: 0.2,
        // Minimal thinking: with the default, one answer took about
        // 60 seconds; US-1 allows 10. Choosing from a closed list into a
        // fixed JSON schema does not need long reasoning.
        thinkingConfig: classificationThinking,
      ),
    );
    return (jpeg) async {
      final clock = Stopwatch()..start();
      _debugLog('Gemini call started (photo ${jpeg.length ~/ 1024} KB)');
      try {
        final response = await model.generateContent([
          Content.multi([
            TextPart(classificationUserPrompt),
            InlineDataPart('image/jpeg', jpeg),
          ]),
        ]);
        // Logged even when classify() already gave up (timeout).
        _debugLog('Gemini answered after ${clock.elapsed}');
        return response.text;
      } catch (e) {
        _debugLog('Gemini failed after ${clock.elapsed}: ${e.runtimeType}: $e');
        rethrow;
      }
    };
  }
}
