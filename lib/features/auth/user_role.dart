/// Account role. It comes from the account (Firestore `users/{uid}.role`),
/// never from a choice the user makes in the app.
enum UserRole {
  resident,
  crew,
  manager;

  /// Reads the role saved in Firestore. An unknown or missing value gives
  /// [UserRole.resident], the role with the fewest permissions.
  static UserRole fromName(Object? name) => UserRole.values.firstWhere(
    (role) => role.name == name,
    orElse: () => UserRole.resident,
  );
}
