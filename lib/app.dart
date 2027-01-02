import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'features/appearance/appearance_controller.dart';
import 'features/report/classification_service.dart';
import 'auth/auth_controller.dart';
import 'features/auth/auth_gate.dart';
import 'features/auth/auth_repository.dart';
import 'features/auth/route_access.dart';
import 'data/app_services.dart';
import 'features/report/firestore_report_repository.dart';
import 'data/issue_repository.dart';
import 'features/report/report_repository.dart';
import 'l10n/app_localizations.dart';
import 'locale_controller.dart';
import 'location/location_service.dart';
import 'features/close_task/after_photo.dart';
import 'features/close_task/repair_checker.dart';
import 'media/photo_processor.dart';
import 'features/report/report_photo.dart';
import 'features/auth/app_user.dart';
import 'features/auth/chosen_role.dart';
import 'features/auth/user_role.dart';
import 'features/priority/priority_context.dart';
import 'routes.dart';
import 'features/ops_room/dashboard_screen.dart';
import 'features/coverage/coverage_repository.dart';
import 'features/daily_route/daily_route_screen.dart';
import 'features/delete_account/delete_account_screen.dart';
import 'features/delete_account/phone_cleanup.dart';
import 'features/drive_mode/drive_mode_screen.dart';
import 'features/drive_mode/drive_services.dart';
import 'features/drive_mode/findings_screen.dart';
import 'features/report/my_reports_screen.dart';
import 'features/report/new_report_screen.dart';
import 'features/profile/profile_screen.dart';
import 'features/staff/add_staff_screen.dart';
import 'features/staff/staff_repository.dart';
import 'features/staff/staff_screen.dart';
import 'features/shift_start/shift_controller.dart';
import 'features/shift_start/shift_store.dart';
import 'features/status_news/status_news.dart';
import 'features/task_problems/task_problem_repository.dart';
import 'features/status_news/status_news_banner.dart';
import 'features/village_map/seen_repository.dart';
import 'features/village_map/village_map_screen.dart';
import 'features/session/session_controller.dart';
import 'features/session/session_gate.dart';
import 'features/auth/remembered_email.dart';
import 'features/auth/role_notice.dart';
import 'features/auth/sign_up_screen.dart';
import 'features/close_task/task_details_screen.dart';
import 'theme.dart';

/// Root widget: login state, theme, languages and the routes table.
///
/// The repositories come from outside: main.dart passes the Firebase ones,
/// tests pass fakes.
class CityLensApp extends StatefulWidget {
  const CityLensApp({
    super.key,
    required this.authRepository,
    required this.issueRepository,
    required this.photoProcessor,
    this.takeAfterPhoto = takeAfterPhotoWithCamera,
    this.locationService = const GeolocatorLocationService(),
    this.classificationService,
    this.reportRepository,
    this.takeReportPhoto = takeReportPhotoWithCamera,
    this.pickReportPhoto = pickReportPhotoFromGallery,
    this.priorityContext,
    this.seenRepository,
    this.staffRepository,
    this.drive,
    this.coverage,
    this.repairChecker,
    this.taskProblems,
    this.phoneCleanup,
    this.shiftStore,
    this.sendWaitingReports,
    this.clock = DateTime.now,
  });

  final AuthRepository authRepository;
  final IssueRepository issueRepository;

  /// Face blur and compression for every photo (FR-23). Tests pass a fake.
  final PhotoProcessor photoProcessor;

  /// The camera for the "after" photo (SF-5). Tests pass a fake one.
  final AfterPhotoTaker takeAfterPhoto;

  /// The device location (SF-2). Tests pass a fake one.
  final LocationService locationService;

  /// AI classification (SF-2). Null: Gemini (created on first use, so
  /// tests that never classify do not need Firebase).
  final ClassificationService? classificationService;

  /// Resident reports (SF-2). Null: Firestore (connects on first use).
  final ReportRepository? reportRepository;

  /// The camera for the report photo (SF-2). Tests pass a fake one.
  final ReportPhotoTaker takeReportPhoto;

  /// The gallery for a report photo (SF-2, FR-73). Tests pass a fake one.
  final ReportPhotoPicker pickReportPhoto;

  /// The priority boosts (SF-3). Null: no boosts are ever loaded (tests);
  /// main.dart passes the real services.
  final PriorityContext? priorityContext;

  /// "I see it too" (SF-22). Null: tests without it.
  final SeenRepository? seenRepository;

  /// The workers of the manager (SF-21). Null: tests without those screens.
  final StaffRepository? staffRepository;

  /// Drive mode (SF-12). Null: the build does not have it, and S-3 and S-4 are
  /// closed.
  final DriveServices? drive;

  /// The coverage map of S-8 (SF-15). Null: tests without it.
  final CoverageRepository? coverage;

  /// The AI check of a repair (SF-24). Null: tests without it.
  final RepairChecker? repairChecker;

  /// Problems with tasks (SF-8). Null: tests without it.
  final TaskProblemRepository? taskProblems;

  /// Empties the phone after an account was deleted (SF-25). Null: tests
  /// without it.
  final PhoneCleanup? phoneCleanup;

  /// The shift of a worker, kept on this phone (SF-26). Null: tests without
  /// it; then a worker starts on S-2.
  final ShiftStore? shiftStore;

  /// Completes when everything saved offline was sent. An automatic sign-out
  /// (FR-65) waits for it. Null: nothing to wait for (tests).
  final Future<void> Function()? sendWaitingReports;

  /// The time for the automatic sign-out and for the wait between emails. Tests pass a fake clock.
  final DateTime Function() clock;

  @override
  State<CityLensApp> createState() => _CityLensAppState();
}

class _CityLensAppState extends State<CityLensApp> {
  // Created once for the whole life of the app.
  late final AuthController _auth = AuthController(
    widget.authRepository,
    clock: widget.clock,
  );

  /// Automatic sign-out after 14 days without use (FR-65).
  late final SessionController _session = SessionController(
    signOut: _auth.signOut,
    sendWaiting: _sendWaiting,
    onUse: (now) => keepRememberedEmail(now: now),
    clock: widget.clock,
  );
  late final ClassificationService _classifier =
      widget.classificationService ?? GeminiClassificationService();
  late final ReportRepository _reports =
      widget.reportRepository ?? FirestoreReportRepository();

  /// Lets us use the Navigator from here, outside of any screen.
  final _navigatorKey = GlobalKey<NavigatorState>();
  late final PriorityContext _priority =
      widget.priorityContext ?? PriorityContext();

  /// The screen of each route name. Which roles may open it is decided by
  /// [canOpenRoute], not here.
  static final Map<String, WidgetBuilder> _screens = {
    AppRoutes.login: (context) => const AuthGate(),
    AppRoutes.signUp: (context) => const SignUpScreen(),
    AppRoutes.shiftStart: (context) => const AuthGate(),
    AppRoutes.dailyRoute: (context) => const DailyRouteScreen(),
    AppRoutes.driveMode: (context) => const DriveModeScreen(),
    AppRoutes.detectionsReview: (context) => const FindingsScreen(),
    AppRoutes.taskDetails: (context) => const TaskDetailsScreen(),
    AppRoutes.newReport: (context) => const NewReportScreen(),
    AppRoutes.myReports: (context) => const MyReportsScreen(),
    AppRoutes.villageMap: (context) => const VillageMapScreen(),
    AppRoutes.dashboard: (context) => const DashboardScreen(),
    AppRoutes.profile: (context) => const ProfileScreen(),
    AppRoutes.deleteAccount: (context) => const DeleteAccountScreen(),
    AppRoutes.staff: (context) => const StaffScreen(),
    AppRoutes.addStaff: (context) => const AddStaffScreen(),
  };

  // Who was signed in the last time the controller notified.
  String? _lastUid;
  UserRole? _lastRole;
  bool? _lastActive;

  // The account whose unsent reports were already picked up.
  String? _unsentCheckedUid;

  // The account whose language was already synced at sign-in.
  String? _languageSyncedUid;

  /// Messages about the resident's reports (SF-23).
  late final StatusNews _news = StatusNews(
    issues: widget.issueRepository,
    reports: _reports,
    seenRepository: widget.seenRepository,
  );
  final _topRoute = TopRouteObserver();

  /// The shift of the signed-in worker (SF-26).
  late final ShiftController? _shifts = switch (widget.shiftStore) {
    null => null,
    final store => ShiftController(store: store, clock: widget.clock),
  };

  /// What [RoleNotice] shows now, or null.
  final _roleToTell = ValueNotifier<UserRole?>(null);

  // Whether nobody was signed in the last time the controller notified. It is
  // false at the app start, so a user who stayed signed in is not a sign-in.
  bool _wasSignedOut = false;

  // A sign-in just happened, and its role was not compared yet.
  bool _roleNotCompared = false;

  @override
  void initState() {
    super.initState();
    _auth.addListener(_onAuthChanged);
    _session.addListener(_sendUnsentReports);
    _session.addListener(_followStatuses);
    appLocale.addListener(_onLanguageChanged);
  }

  @override
  void dispose() {
    appLocale.removeListener(_onLanguageChanged);
    _auth.removeListener(_onAuthChanged);
    _session.dispose();
    _news.dispose();
    _shifts?.dispose();
    _roleToTell.dispose();
    _auth.dispose();
    // Only the one created here; a given one belongs to whoever made it.
    if (widget.priorityContext == null) _priority.dispose();
    super.dispose();
  }

  /// Finishes the reports that this account left unsent on this phone, once
  /// per app start or login. Not before the session check: an account that
  /// was away too long is signed out first (FR-65).
  void _sendUnsentReports() {
    final uid = _auth.user?.uid;
    if (_session.isBlocked && uid != null) return;
    if (uid == _unsentCheckedUid) return;
    _unsentCheckedUid = uid;
    if (uid != null) unawaited(_reports.sendUnsent(uid));
  }

  /// Only for residents, and not before the session check, like the unsent
  /// reports. At the app start nobody is known yet, which is not a sign-out.
  void _followStatuses() {
    if (_auth.status == AuthStatus.loading) return;
    final user = _auth.user;
    if (user == null) {
      _news.stop();
    } else if (!_session.isBlocked &&
        user.profileExists &&
        user.role == UserRole.resident) {
      unawaited(_news.start(user.uid));
    }
  }

  /// Before an automatic sign-out: the unsent reports, and Firestore's queue.
  Future<void> _sendWaiting() async {
    final uid = _auth.user?.uid;
    await Future.wait([
      if (uid != null) _reports.sendUnsent(uid),
      ?widget.sendWaitingReports?.call(),
    ]);
  }

  /// Every language change while signed in is also saved in the account.
  void _onLanguageChanged() => _auth.saveLanguage(appLocale.value.languageCode);

  /// At sign-in (FR-2): the account's language wins, so the user gets the
  /// same language on every device. An older account without a language
  /// gets the language chosen on this device. Only once per sign-in, and
  /// only when `users/{uid}` exists: right after sign-up Firebase signs the
  /// user in before the app writes that document (with the language), so
  /// we wait for it instead of updating a document that is not there yet.
  /// Later changes go from the app to the account, never back.
  void _syncLanguageOnSignIn(AppUser user) {
    if (!user.profileExists || user.uid == _languageSyncedUid) return;
    _languageSyncedUid = user.uid;
    final saved = user.language;
    if (saved != null) {
      setAppLanguage(saved);
    } else {
      _auth.saveLanguage(appLocale.value.languageCode);
    }
  }

  /// After a sign-in, and only once: when the account has another role than
  /// the one picked on S-0, a short message says which account this is
  /// (FR-70). The home screen is already the right one, so nothing is blocked.
  void _compareChosenRole(AppUser? user) {
    if (user == null) {
      _wasSignedOut = true;
      _roleNotCompared = false;
      _roleToTell.value = null;
      return;
    }
    if (_wasSignedOut) _roleNotCompared = true;
    _wasSignedOut = false;
    // Until the document exists the role is only a default.
    if (!_roleNotCompared || !user.profileExists) return;
    _roleNotCompared = false;
    final picked = chosenRole.value;
    if (picked != null && picked != user.role) _roleToTell.value = user.role;
  }

  /// When the user signs in or out, or the role changes in the console,
  /// every screen above "/" belongs to the old state. We close them all, so
  /// AuthGate at "/" shows the right screen (S-1 or the new home screen).
  /// This works wherever the change came from, not only from the drawer.
  void _onAuthChanged() {
    final user = _auth.user;
    _session.onUserChanged(user?.uid);
    _sendUnsentReports();
    _followStatuses();
    // The findings of a drive belong to one account.
    widget.drive?.findings.onUserChanged(user?.uid);
    // Each worker has an own shift. A manager has none.
    _shifts?.onUserChanged(user?.role == UserRole.crew ? user?.uid : null);
    if (user == null) _languageSyncedUid = null;
    if (user != null) _syncLanguageOnSignIn(user);
    _compareChosenRole(user);
    // A removed worker leaves every screen at once (SF-21).
    if (user?.uid == _lastUid &&
        user?.role == _lastRole &&
        user?.active == _lastActive) {
      return;
    }
    _lastActive = user?.active;
    _lastUid = user?.uid;
    _lastRole = user?.role;
    _navigatorKey.currentState?.popUntil((route) => route.isFirst);
  }

  /// Builds the route for [settings.name] (FR-3). A route the current role
  /// may not open shows AuthGate instead, which is S-1 or the role's own
  /// home screen.
  Route<void> _onGenerateRoute(RouteSettings settings) {
    final screen = _screens[settings.name] ?? _screens[AppRoutes.login]!;
    return MaterialPageRoute(
      // Keeps the name and the arguments (for example the issue id for S-5).
      settings: settings,
      builder: (context) => _RoleGuard(routeName: settings.name, child: screen),
    );
  }

  @override
  Widget build(BuildContext context) {
    // AuthScope is above MaterialApp, so every route can read the user.
    return AuthScope(
      controller: _auth,
      child: SessionScope(
        controller: _session,
        child: AppServices(
          issues: widget.issueRepository,
          photoProcessor: widget.photoProcessor,
          takeAfterPhoto: widget.takeAfterPhoto,
          location: widget.locationService,
          classifier: _classifier,
          reports: _reports,
          takeReportPhoto: widget.takeReportPhoto,
          pickReportPhoto: widget.pickReportPhoto,
          priority: _priority,
          seen: widget.seenRepository,
          staff: widget.staffRepository,
          drive: widget.drive,
          coverage: widget.coverage,
          repairChecker: widget.repairChecker,
          problems: widget.taskProblems,
          phoneCleanup: widget.phoneCleanup,
          shifts: _shifts,
          // Rebuilds MaterialApp when the language or the appearance changes.
          child: ListenableBuilder(
            listenable: Listenable.merge([appLocale, appAppearance]),
            builder: (context, _) {
              return MaterialApp(
                navigatorKey: _navigatorKey,
                navigatorObservers: [_topRoute],
                onGenerateTitle: (context) =>
                    AppLocalizations.of(context).appName,
                debugShowCheckedModeBanner: false,
                theme: buildLightTheme(),
                darkTheme: buildDarkTheme(),
                themeMode: appAppearance.value,
                locale: appLocale.value,
                supportedLocales: AppLocalizations.supportedLocales,
                localizationsDelegates: const [
                  AppLocalizations.delegate, // our texts from the .arb files
                  // Built-in texts and RTL for Material, Cupertino and widgets.
                  // In Flutter 3.50 they come from material_ui.
                  ...GlobalMaterialLocalizations.delegates,
                ],
                initialRoute: AppRoutes.login,
                // Every named route goes through the role check.
                onGenerateRoute: _onGenerateRoute,
                // Above every screen: nothing shows before the session check.
                builder: (context, child) => SessionGate(
                  child: StatusNewsBanner(
                    news: _news,
                    topRoute: _topRoute.name,
                    navigatorKey: _navigatorKey,
                    child: RoleNotice(role: _roleToTell, child: child!),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Shows [child] only while the signed-in role may open [routeName].
///
/// The check runs again on every auth change (AuthScope.of subscribes), so
/// a screen that became forbidden never shows, not even for one frame
/// before [_CityLensAppState._onAuthChanged] closes it.
class _RoleGuard extends StatelessWidget {
  const _RoleGuard({required this.routeName, required this.child});

  final String? routeName;
  final WidgetBuilder child;

  @override
  Widget build(BuildContext context) {
    final user = AuthScope.of(context).user;
    return canOpenRoute(
              routeName,
              user?.role,
              driveMode: AppServices.of(context).drive != null,
            ) &&
            (user?.active ?? true)
        ? child(context)
        : const AuthGate();
  }
}
