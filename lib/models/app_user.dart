import 'user_role.dart';

/// The signed-in user: Firebase Auth account + the `users/{uid}` document.
class AppUser {
  const AppUser({required this.uid, required this.email, required this.role});

  final String uid;
  final String email;
  final UserRole role;
}
