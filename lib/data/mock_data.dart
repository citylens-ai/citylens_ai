// Fake data for the visual prototype. Nothing here comes from a server.
// TODO: Replace with Firestore data (milestones M3-M6).

import '../models/detection.dart';
import '../models/issue.dart';
import '../models/report.dart';
import '../models/user_role.dart';

/// Role chosen with the temporary "Demo: enter as" buttons on S-1.
/// TODO: Remove when real login exists. The role must come from the account.
UserRole demoRole = UserRole.resident;

/// Today's route for the crew (S-2), already in stop order.
const List<Issue> mockRouteIssues = [
  Issue(
    id: 'i1',
    type: IssueType.pothole,
    severity: 5,
    place: 'ליד בית הספר',
    reportersCount: 14,
    waitingDays: 3,
    status: IssueStatus.planned,
    descriptionHe: 'בור עמוק בכביש ליד בית הספר',
    descriptionAr: 'حفرة عميقة في الشارع بجانب المدرسة',
    descriptionEn: 'Deep pothole in the road next to the school',
  ),
  Issue(
    id: 'i2',
    type: IssueType.waste,
    severity: 3,
    place: 'רחוב ראשי',
    reportersCount: 2,
    waitingDays: 1,
    status: IssueStatus.planned,
    descriptionHe: 'ערימת פסולת על המדרכה',
    descriptionAr: 'كومة نفايات على الرصيف',
    descriptionEn: 'Pile of waste on the sidewalk',
  ),
  Issue(
    id: 'i3',
    type: IssueType.brokenSidewalk,
    severity: 3,
    place: 'שכונת הזיתים',
    reportersCount: 1,
    waitingDays: 6,
    status: IssueStatus.planned,
    descriptionHe: 'אבני מדרכה שבורות ובולטות',
    descriptionAr: 'بلاط رصيف مكسور وبارز',
    descriptionEn: 'Broken, raised sidewalk tiles',
  ),
  Issue(
    id: 'i4',
    type: IssueType.brokenLight,
    severity: 4,
    place: 'כיכר הכניסה',
    reportersCount: 5,
    waitingDays: 2,
    status: IssueStatus.planned,
    descriptionHe: 'פנס רחוב לא דולק בכיכר',
    descriptionAr: 'عمود إنارة لا يعمل في الدوّار',
    descriptionEn: 'Streetlight not working at the roundabout',
  ),
  Issue(
    id: 'i5',
    type: IssueType.pothole,
    severity: 2,
    place: 'רחוב הגפן',
    reportersCount: 3,
    waitingDays: 4,
    status: IssueStatus.planned,
    descriptionHe: 'בור קטן בצד הכביש',
    descriptionAr: 'حفرة صغيرة على جانب الشارع',
    descriptionEn: 'Small pothole at the side of the road',
  ),
  Issue(
    id: 'i6',
    type: IssueType.waste,
    severity: 2,
    place: 'ליד המגרש',
    reportersCount: 1,
    waitingDays: 0,
    status: IssueStatus.received,
    descriptionHe: 'שקיות אשפה ליד מגרש הכדורגל',
    descriptionAr: 'أكياس قمامة بجانب ملعب كرة القدم',
    descriptionEn: 'Trash bags next to the football field',
  ),
];

/// Route summary from the Routes API (S-2).
const int mockRouteKm = 14;
const String mockRouteDuration = '2:40';

/// Drive session counters (S-3).
const int mockCaptureEveryMeters = 50;
const int mockCapturedCount = 42;
const int mockDetectedCount = 2;

/// AI detections waiting for review (S-4).
const List<Detection> mockDetections = [
  Detection(
    id: 'd1',
    type: IssueType.brokenLight,
    severity: 4,
    place: 'רחוב ראשי, ליד הצומת',
    confidence: 0.87,
  ),
  Detection(
    id: 'd2',
    type: IssueType.pothole,
    severity: 3,
    place: 'רחוב הגפן 12',
    confidence: 0.74,
  ),
  Detection(
    id: 'd3',
    type: IssueType.waste,
    severity: 2,
    place: 'ליד הגן הציבורי',
    confidence: 0.66,
  ),
];

/// What the AI "suggests" for the resident's new report (S-6).
const IssueType mockSuggestedType = IssueType.brokenLight;
const String mockSuggestedDescriptionHe = 'פנס רחוב שבור ליד צומת';
const String mockSuggestedDescriptionAr = 'عمود إنارة معطّل قرب التقاطع';
const String mockSuggestedDescriptionEn = 'Broken streetlight near a junction';

/// The suggested description in the app language ('he', 'ar' or 'en').
String mockSuggestedDescription(String languageCode) => switch (languageCode) {
  'ar' => mockSuggestedDescriptionAr,
  'en' => mockSuggestedDescriptionEn,
  _ => mockSuggestedDescriptionHe,
};

/// The resident's own reports (S-7), newest first.
/// Descriptions are the resident's own text, so they stay in one language.
final List<Report> mockMyReports = [
  Report(
    id: 'r1',
    type: IssueType.brokenLight,
    date: DateTime(2026, 11, 12),
    status: IssueStatus.planned,
    description: 'פנס לא דולק ליד הגן הציבורי',
  ),
  Report(
    id: 'r2',
    type: IssueType.pothole,
    date: DateTime(2026, 11, 9),
    status: IssueStatus.fixed,
    description: 'בור גדול ליד תחנת האוטובוס',
  ),
  Report(
    id: 'r3',
    type: IssueType.waste,
    date: DateTime(2026, 11, 3),
    status: IssueStatus.received,
    description: 'שקיות זבל ליד הפח הירוק',
  ),
];

/// Manager dashboard metrics (S-8).
const double mockAvgResponseDays = 2.1;
const int mockOpenIssues = 18;
const int mockApprovedPercent = 84;
final DateTime mockRangeFrom = DateTime(2026, 11, 1);
final DateTime mockRangeTo = DateTime(2026, 11, 30);
const String mockRepeatedPlace = 'רחוב ראשי';
const IssueType mockRepeatedType = IssueType.pothole;
const int mockRepeatedCount = 3;
