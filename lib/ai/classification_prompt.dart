// The exact instructions and the fixed JSON schema sent to Gemini for a
// report photo (SF-2, FR-5; PRD section 11, "התנהגות ה-AI: סיווג תמונה").
// Only the blurred photo and this text are sent: no name, no user id, no
// location.

import 'package:firebase_ai/firebase_ai.dart';

import '../models/issue.dart';

/// The Gemini model for classification. One constant, so it is easy to
/// change (PRD open question 1). gemini-3.8-flash: stable, free tier,
/// image input and JSON output (Firebase AI Logic docs, 13.12.2026).
const String classificationModel = 'gemini-3.8-flash';

/// The rules for the model. Sent as the system instruction of every call.
const String classificationSystemInstruction = '''
You classify one photo of a public-infrastructure problem in a village.
Allowed types: pothole, broken_light, waste, broken_sidewalk, other.
Severity: 1 = cosmetic, 3 = needs fixing soon, 5 = immediate danger to people or vehicles.
Rules: describe only the infrastructure problem. Never describe, identify or guess
anything about people, faces, vehicles, license plates, text, or the exact location.
If the photo shows no infrastructure problem, set issueFound to false.
Each description is one short sentence, at most 120 characters.''';

/// The request that goes with the photo.
const String classificationUserPrompt =
    'Classify this photo. Write descriptionHe in Hebrew, descriptionAr in '
    'Arabic and descriptionEn in English.';

/// The fixed JSON answer (PRD section 11). The model must answer in exactly
/// this shape; the app checks it again (parseClassification).
Schema classificationSchema() => Schema.object(
  properties: {
    'issueFound': Schema.boolean(
      description: 'False when the photo shows no infrastructure problem.',
    ),
    'type': Schema.enumString(
      enumValues: [for (final type in IssueType.values) type.code],
    ),
    'severity': Schema.integer(minimum: 1, maximum: 5),
    'confidence': Schema.number(
      minimum: 0,
      maximum: 1,
      description: 'How sure the classification is, from 0 to 1.',
    ),
    'descriptionHe': Schema.string(
      description: 'One short sentence in Hebrew, at most 120 characters.',
    ),
    'descriptionAr': Schema.string(
      description: 'One short sentence in Arabic, at most 120 characters.',
    ),
    'descriptionEn': Schema.string(
      description: 'One short sentence in English, at most 120 characters.',
    ),
  },
  optionalProperties: ['descriptionEn'],
  propertyOrdering: [
    'issueFound',
    'type',
    'severity',
    'confidence',
    'descriptionHe',
    'descriptionAr',
    'descriptionEn',
  ],
);
