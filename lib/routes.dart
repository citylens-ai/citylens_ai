/// Route names for all screens. Use these constants instead of raw strings.
class AppRoutes {
  /// The first route. AuthGate shows S-1 Login or the role's home screen.
  static const String login = '/'; // S-1
  static const String signUp = '/sign-up'; // S-1 sign-up
  static const String dailyRoute = '/daily-route'; // S-2
  /// S-10. The home of the crew at "/", which becomes S-2 during a shift.
  static const String shiftStart = '/shift-start';
  static const String driveMode = '/drive-mode'; // S-3
  static const String detectionsReview = '/detections-review'; // S-4
  static const String taskDetails = '/task-details'; // S-5
  static const String newReport = '/new-report'; // S-6
  static const String myReports = '/my-reports'; // S-7
  static const String villageMap = '/village-map'; // S-9
  static const String dashboard = '/dashboard'; // S-8
  static const String profile = '/profile'; // S-12
  static const String deleteAccount = '/profile/delete-account'; // S-15
  static const String staff = '/staff'; // S-13
  static const String addStaff = '/staff/add'; // S-14
}
