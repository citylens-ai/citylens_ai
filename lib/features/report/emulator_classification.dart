import 'dart:convert';
import 'dart:typed_data';

/// Starts every description the fake AI writes, in every language.
const String fakeAiLabel = '[EMULATOR - FAKE AI]';

/// The model call in emulator mode. Firebase AI Logic has no emulator, and
/// the real service does not accept a user of the Auth emulator. The answer
/// is always the same and goes through the real parser. A pothole, because
/// the seeded near-duplicates (FR-9) are potholes too.
Future<String?> fakeEmulatorModelCall(Uint8List jpeg) async => jsonEncode({
  'issueFound': true,
  'type': 'pothole',
  'severity': 3,
  'confidence': 0.9,
  'descriptionHe': '$fakeAiLabel Pothole in the road',
  'descriptionAr': '$fakeAiLabel Pothole in the road',
  'descriptionEn': '$fakeAiLabel Pothole in the road',
});
