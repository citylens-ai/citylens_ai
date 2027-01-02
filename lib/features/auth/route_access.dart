import 'user_role.dart';
import '../../routes.dart';

/// Who may open each named route (FR-3, NFR-5).
///
/// [role] is null when nobody is signed in. Every route opened by name goes
/// through this check (see `onGenerateRoute` in app.dart), so a resident
/// cannot reach the ops room even with `Navigator.pushNamed('/dashboard')`.
/// The real protection of the data is in firestore.rules; this check keeps
/// the screens consistent with them.
///
/// [driveMode]: this build has drive mode (SF-12). It is off by default.
bool canOpenRoute(
  String? route,
  UserRole? role, {
  bool driveMode = false,
}) => switch (route) {
  // AuthGate itself decides what to show.
  AppRoutes.login => true,
  // Sign-up is only for people who are not signed in.
  AppRoutes.signUp => role == null,
  // The personal area is for every signed-in user. So is reporting: crew and
  // managers see problems too (FR-75), and S-7 shows only their own reports.
  AppRoutes.profile ||
  AppRoutes.newReport ||
  AppRoutes.myReports => role != null,
  // SF-25: the management closes the accounts of the staff.
  AppRoutes.deleteAccount => role == UserRole.resident,
  // FR-33: the village map is for residents; the staff have S-2 and S-8.
  AppRoutes.villageMap => role == UserRole.resident,
  // SF-26: only a worker opens a shift.
  AppRoutes.shiftStart => role == UserRole.crew,
  // The manager can also do everything the crew can (PRD section 4).
  AppRoutes.dailyRoute ||
  AppRoutes.taskDetails => role == UserRole.crew || role == UserRole.manager,
  AppRoutes.dashboard ||
  AppRoutes.staff ||
  AppRoutes.addStaff => role == UserRole.manager,
  AppRoutes.driveMode || AppRoutes.detectionsReview =>
    driveMode && (role == UserRole.crew || role == UserRole.manager),
  // Unknown route names are never allowed.
  _ => false,
};

/// The route of each role's home screen: the screen AuthGate shows at "/".
/// A worker without an open shift starts on S-10 (SF-26): [beforeShift].
String homeRouteFor(UserRole role, {bool beforeShift = false}) =>
    switch (role) {
      UserRole.resident => AppRoutes.newReport,
      UserRole.crew =>
        beforeShift ? AppRoutes.shiftStart : AppRoutes.dailyRoute,
      UserRole.manager => AppRoutes.dashboard,
    };
