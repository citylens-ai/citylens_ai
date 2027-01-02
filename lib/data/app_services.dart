import 'package:material_ui/material_ui.dart';

import '../features/report/classification_service.dart';
import '../location/location_service.dart';
import '../features/close_task/after_photo.dart';
import '../features/close_task/repair_checker.dart';
import '../media/photo_processor.dart';
import '../features/report/report_photo.dart';
import '../features/priority/priority_context.dart';
import 'issue_repository.dart';
import '../features/report/report_repository.dart';
import '../features/coverage/coverage_repository.dart';
import '../features/delete_account/phone_cleanup.dart';
import '../features/drive_mode/drive_services.dart';
import '../features/shift_start/shift_controller.dart';
import '../features/staff/staff_repository.dart';
import '../features/task_problems/task_problem_repository.dart';
import '../features/village_map/seen_repository.dart';

/// The data services every screen can use, given once above MaterialApp.
///
/// main.dart passes the Firestore repositories, the on-device photo
/// processor and the real camera; tests pass fakes. A screen reads them
/// with `AppServices.of(context)`, so it never creates a Firestore object
/// itself and can be tested without Firebase. Other features add their own
/// services here.
class AppServices extends InheritedWidget {
  const AppServices({
    super.key,
    required this.issues,
    required this.photoProcessor,
    required this.takeAfterPhoto,
    required this.location,
    required this.classifier,
    required this.reports,
    required this.takeReportPhoto,
    required this.pickReportPhoto,
    required this.priority,
    this.seen,
    this.staff,
    this.drive,
    this.coverage,
    this.repairChecker,
    this.problems,
    this.phoneCleanup,
    this.shifts,
    required super.child,
  });

  final IssueRepository issues;

  /// Blurs, cleans and compresses every photo before it is saved (FR-23).
  final PhotoProcessor photoProcessor;

  /// Opens the camera for the "after" photo of a task (SF-5, FR-21).
  final AfterPhotoTaker takeAfterPhoto;

  /// The device location for a resident report (SF-2, FR-4).
  final LocationService location;

  /// AI classification of a report photo (SF-2, FR-5).
  final ClassificationService classifier;

  /// Saves a resident report: photo, issue and report (SF-2, FR-4).
  final ReportRepository reports;

  /// Opens the camera for the report photo (SF-2, FR-4).
  final ReportPhotoTaker takeReportPhoto;

  /// Opens the gallery for a report photo (SF-2, FR-73).
  final ReportPhotoPicker pickReportPhoto;

  /// The priority boosts this device knows (SF-3, FR-39, FR-40).
  final PriorityContext priority;

  /// "I see it too" (SF-22). Null in tests that do not use it: then the
  /// button and its entries in S-7 are not there.
  final SeenRepository? seen;

  /// The workers, for the manager's screens (SF-21). Null in tests that do not
  /// open them.
  final StaffRepository? staff;

  /// Drive mode (SF-12). Null when the build does not have it.
  final DriveServices? drive;

  /// The coverage map of the manager (SF-15). Null in tests without it: then
  /// S-8 has no switch for it.
  final CoverageRepository? coverage;

  /// The AI check of a repair (SF-24). Null: tasks are closed without it.
  final RepairChecker? repairChecker;

  /// Problems with tasks (SF-8). Null in tests without them: then S-2, S-5 and
  /// S-8 are as before.
  final TaskProblemRepository? problems;

  /// Empties the phone after an account was deleted (SF-25). Null in tests
  /// without it.
  final PhoneCleanup? phoneCleanup;

  /// The shift of the worker (SF-26). Null in tests without it: then a worker
  /// starts on S-2.
  final ShiftController? shifts;

  static AppServices of(BuildContext context) {
    final services = context.dependOnInheritedWidgetOfExactType<AppServices>();
    assert(services != null, 'No AppServices above this context');
    return services!;
  }

  @override
  bool updateShouldNotify(AppServices oldWidget) =>
      issues != oldWidget.issues ||
      photoProcessor != oldWidget.photoProcessor ||
      takeAfterPhoto != oldWidget.takeAfterPhoto ||
      location != oldWidget.location ||
      classifier != oldWidget.classifier ||
      reports != oldWidget.reports ||
      takeReportPhoto != oldWidget.takeReportPhoto ||
      pickReportPhoto != oldWidget.pickReportPhoto ||
      priority != oldWidget.priority ||
      seen != oldWidget.seen ||
      staff != oldWidget.staff ||
      drive != oldWidget.drive ||
      coverage != oldWidget.coverage ||
      repairChecker != oldWidget.repairChecker ||
      problems != oldWidget.problems ||
      phoneCleanup != oldWidget.phoneCleanup ||
      shifts != oldWidget.shifts;
}
