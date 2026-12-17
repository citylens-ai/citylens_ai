import 'package:flutter/foundation.dart';

/// Mock roles for the UI sandbox (mirrors the 3 CityLens AI roles without
/// importing auth/data controllers).
enum PreviewRole { citizen, worker, manager }

/// Mock report status for previewing StatusChips and My Reports / Ops Room.
enum PreviewIssueStatus { received, planned, fixed }

/// Screen catalog entries for the standalone UI Preview / Sandbox.
enum PreviewPageId {
  tokenGallery,
  s0RoleSelect,
  s1Login,
  s11SignUp,
  s6NewReport,
  s6LocationPicker,
  s7MyReports,
  s2DailyRoute,
  s5TaskDetails,
  s8OpsRoom,
}

@immutable
class PreviewPageSpec {
  const PreviewPageSpec({
    required this.id,
    required this.code,
    required this.title,
    required this.roleLabel,
    required this.states,
    required this.integrationTarget,
  });

  final PreviewPageId id;
  final String code;
  final String title;
  final String roleLabel;
  final List<String> states;
  final String integrationTarget;
}

@immutable
class PreviewIssueItem {
  const PreviewIssueItem({
    required this.id,
    required this.title,
    required this.typeLabel,
    required this.description,
    required this.severity,
    required this.status,
    required this.dateLabel,
    required this.priorityScore,
    required this.priorityReason,
    this.isUrgent = false,
    this.isOfflineQueued = false,
  });

  final String id;
  final String title;
  final String typeLabel;
  final String description;
  final int severity;
  final PreviewIssueStatus status;
  final String dateLabel;
  final int priorityScore;
  final String priorityReason;
  final bool isUrgent;
  final bool isOfflineQueued;
}

// TODO(integration): connect to AuthController, NewReportController,
// DailyRouteController, and AppServices in Step 5.
const List<PreviewPageSpec> previewPages = [
  PreviewPageSpec(
    id: PreviewPageId.tokenGallery,
    code: 'TOKENS',
    title: 'Theme & Shape Tokens',
    roleLabel: 'Design System',
    states: ['Default Tokens', 'Contrast & Touch Targets'],
    integrationTarget: 'ThemeData + AppColors (lib/theme.dart)',
  ),
  PreviewPageSpec(
    id: PreviewPageId.s0RoleSelect,
    code: 'S-0',
    title: 'Role Selection / Welcome',
    roleLabel: 'Public / Entry',
    states: ['Default', 'Card Highlighted'],
    integrationTarget: 'AuthGate + AuthController',
  ),
  PreviewPageSpec(
    id: PreviewPageId.s1Login,
    code: 'S-1',
    title: 'Login Screen',
    roleLabel: 'Citizen / Worker / Manager',
    states: [
      'Citizen Mode',
      'Worker / Manager Mode',
      'Loading',
      'Wrong Credentials Error',
      'Forgot Password Dialog',
      'Google Sign-In Loading',
      'Google Sign-In Error',
    ],
    integrationTarget: 'AuthController.signIn',
  ),
  PreviewPageSpec(
    id: PreviewPageId.s11SignUp,
    code: 'S-11',
    title: 'Sign-Up Screen',
    roleLabel: 'Citizen Only',
    states: [
      'Idle',
      'Validation / Password Mismatch',
      'Email Sign-Up Loading',
      'Google Sign-In Loading',
      'Google Sign-In Error',
      'Success → S-6',
    ],
    integrationTarget: 'AuthController.signUp',
  ),
  PreviewPageSpec(
    id: PreviewPageId.s6NewReport,
    code: 'S-6',
    title: 'New Report Screen',
    roleLabel: 'Resident Home',
    states: [
      'Empty Camera Prompt',
      'Blurring / Compressing',
      'AI Analyzing',
      'AI Confident (>= 0.75)',
      'AI Unsure (0.50–0.75)',
      'AI Unavailable Fallback',
      'No Problem / Camera Error',
      'No Location Fix Warning',
      'Sent Confirmation',
      'Offline Queued',
    ],
    integrationTarget: 'NewReportController + PhotoProcessor + Classifier',
  ),
  PreviewPageSpec(
    id: PreviewPageId.s6LocationPicker,
    code: 'S-6 Map',
    title: 'Location Picker Overlay',
    roleLabel: 'Resident',
    states: ['Active Map Pan', 'Offline Tiles Fallback'],
    integrationTarget: 'LocationService + flutter_map',
  ),
  PreviewPageSpec(
    id: PreviewPageId.s7MyReports,
    code: 'S-7',
    title: 'My Reports Screen',
    roleLabel: 'Resident',
    states: ['Active List', 'Offline Waiting to Send', 'Empty State'],
    integrationTarget: 'ReportRepository.watchMyReports',
  ),
  PreviewPageSpec(
    id: PreviewPageId.s2DailyRoute,
    code: 'S-2',
    title: 'Daily Route Screen',
    roleLabel: 'Crew & Manager',
    states: ['Active Route', 'Empty State', 'No GPS Depot Notice', 'Offline Map'],
    integrationTarget: 'DailyRouteController',
  ),
  PreviewPageSpec(
    id: PreviewPageId.s5TaskDetails,
    code: 'S-5',
    title: 'Task Details & Close',
    roleLabel: 'Crew & Manager',
    states: ['Before After-Photo', 'After-Photo Captured', 'Submitting', 'Closed'],
    integrationTarget: 'IssueRepository.closeIssue + AfterPhotoTaker',
  ),
  PreviewPageSpec(
    id: PreviewPageId.s8OpsRoom,
    code: 'S-8',
    title: 'Ops Room / Manager Dashboard',
    roleLabel: 'Manager Home',
    states: [
      'Live Map + List',
      'Empty Filter Match',
      'Urgent Toggle Active',
      'Offline Map Notice',
      'Status & Queue Tab',
      'Metrics Tab',
    ],
    integrationTarget: 'IssueRepository.watchAll + PriorityContext',
  ),
];

// TODO(integration): replace mockIssues with live Firestore stream via AppServices.
const List<PreviewIssueItem> mockPreviewIssues = [
  PreviewIssueItem(
    id: 'mock-101',
    title: 'בור עמוק ליד בית הספר',
    typeLabel: 'כביש / בור',
    description: 'בור רחב בנתיב הימני סמוך למעבר החצייה של בית הספר היסודי.',
    severity: 5,
    status: PreviewIssueStatus.received,
    dateLabel: 'היום, 08:40',
    priorityScore: 94,
    priorityReason: 'חומרה 5 • קרוב לבית ספר • גשם צפוי',
    isUrgent: true,
  ),
  PreviewIssueItem(
    id: 'mock-102',
    title: 'פנס רחוב כבוי בצומת המרכזי',
    typeLabel: 'תאורה',
    description: 'שני פנסי רחוב אינם דולקים מאז אתמול בערב.',
    severity: 3,
    status: PreviewIssueStatus.planned,
    dateLabel: 'אתמול, 21:15',
    priorityScore: 68,
    priorityReason: 'חומרה 3 • ציר מרכזי • ממתין יום 1',
  ),
  PreviewIssueItem(
    id: 'mock-103',
    title: 'גזם ופסולת חוסמים מדרכה',
    typeLabel: 'ניקיון',
    description: 'ערימת גזם על המדרכה מול המרפאה הקהילתית.',
    severity: 2,
    status: PreviewIssueStatus.fixed,
    dateLabel: 'לפני 3 ימים',
    priorityScore: 42,
    priorityReason: 'חומרה 2 • טופל ונסגר',
    isOfflineQueued: true,
  ),
];
