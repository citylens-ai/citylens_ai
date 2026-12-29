import 'package:citylens_ai/features/report/classification_prompt.dart';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter_test/flutter_test.dart';

// The model settings that keep the answer within 10 seconds (US-1).
// Measured on a real phone (13.12.2026): gemini-3.8-flash about 60 s with
// default thinking, 15.5 s with LOW; gemini-3.5-flash-lite with MINIMAL 4.6 s.
void main() {
  test('uses the fast light model (PRD open question 1)', () {
    expect(classificationModel, 'gemini-3.5-flash-lite');
  });

  test('asks for minimal thinking in every request', () {
    expect(classificationThinking.toJson(), {'thinkingLevel': 'MINIMAL'});

    final config = GenerationConfig(thinkingConfig: classificationThinking);
    expect(config.toJson()['thinkingConfig'], {'thinkingLevel': 'MINIMAL'});
  });
}
