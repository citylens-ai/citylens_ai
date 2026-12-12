import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'auth/firebase_auth_repository.dart';
import 'firebase_options.dart';

Future<void> main() async {
  // Needed before any plugin call that happens before runApp.
  WidgetsFlutterBinding.ensureInitialized();
  // Connects to our Firebase project (settings from `flutterfire configure`).
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(CityLensApp(authRepository: FirebaseAuthRepository()));
}
