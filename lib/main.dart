import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'ai/classification_service.dart';
import 'app.dart';
import 'app_check.dart';
import 'auth/firebase_auth_repository.dart';
import 'data/firestore_issue_repository.dart';
import 'data/firestore_report_repository.dart';
import 'media/on_device_photo_processor.dart';
import 'firebase_options.dart';
import 'locale_controller.dart';
import 'priority/places_source.dart';
import 'priority/priority_context.dart';
import 'priority/rain_source.dart';

Future<void> main() async {
  // Needed before any plugin call that happens before runApp.
  WidgetsFlutterBinding.ensureInitialized();
  // Connects to our Firebase project (settings from `flutterfire configure`).
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // Before any AI call: Firebase AI Logic refuses requests without a valid
  // App Check token (enforced in the console).
  await activateAppCheck();
  // The last language chosen on this device (FR-2), so the first frame is
  // already in that language.
  await loadSavedLanguage();
  runApp(
    CityLensApp(
      authRepository: FirebaseAuthRepository(),
      issueRepository: FirestoreIssueRepository(),
      photoProcessor: OnDevicePhotoProcessor(),
      classificationService: GeminiClassificationService(),
      reportRepository: FirestoreReportRepository(),
      // SF-3: free services, loaded only on crew and manager screens.
      priorityContext: PriorityContext(
        places: OverpassPlacesSource(),
        rain: OpenMeteoRainSource(),
      ),
    ),
  );
}
