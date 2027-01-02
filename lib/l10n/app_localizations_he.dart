// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hebrew (`he`).
class AppLocalizationsHe extends AppLocalizations {
  AppLocalizationsHe([String locale = 'he']) : super(locale);

  @override
  String get appName => 'CityLens AI';

  @override
  String get languageNameNative => 'עברית';

  @override
  String get demoNoBackend => 'הדגמה בלבד – אין עדיין שרת';

  @override
  String get appLogoLabel => 'הלוגו של CityLens AI';

  @override
  String get loginTagline => 'עין חכמה לתחזוקת היישוב';

  @override
  String get aiSuggestion => 'הצעת AI';

  @override
  String get aiDetection => 'זיהוי AI';

  @override
  String get emailLabel => 'דוא\"ל:';

  @override
  String get emailHint => 'name@example.com';

  @override
  String get passwordLabel => 'סיסמה:';

  @override
  String get showPassword => 'הצג סיסמה';

  @override
  String get hidePassword => 'הסתר סיסמה';

  @override
  String get rememberMe => 'זכור אותי';

  @override
  String signedOutInactive(int days) {
    return 'לא השתמשת באפליקציה במשך $days יום, לכן יש להיכנס שוב.';
  }

  @override
  String get forgotPassword => 'שכחתי סיסמה';

  @override
  String get createAccount => 'אין לך חשבון? הרשמה';

  @override
  String get emailRequired => 'יש להזין דוא\"ל';

  @override
  String get emailInvalid => 'כתובת הדוא\"ל אינה תקינה';

  @override
  String get passwordRequired => 'יש להזין סיסמה';

  @override
  String passwordTooShort(int min) {
    return 'הסיסמה צריכה להכיל לפחות $min תווים';
  }

  @override
  String passwordHelper(int min) {
    return 'לפחות $min תווים';
  }

  @override
  String get passwordsDoNotMatch => 'הסיסמאות אינן תואמות';

  @override
  String get authErrorInvalidCredentials => 'דוא\"ל או סיסמה שגויים';

  @override
  String get authErrorEmailInUse => 'כבר קיים חשבון עם הדוא\"ל הזה';

  @override
  String get authErrorWeakPassword => 'הסיסמה חלשה מדי';

  @override
  String get authErrorTooManyRequests =>
      'יותר מדי ניסיונות. נסו שוב בעוד כמה דקות';

  @override
  String get authErrorNetwork => 'אין חיבור לאינטרנט. בדקו את החיבור ונסו שוב';

  @override
  String get authErrorUnknown => 'משהו השתבש. נסו שוב';

  @override
  String get signUpTitle => 'יצירת חשבון';

  @override
  String get signUpIntro =>
      'חשבון חדש נפתח כתושב. אנשי צוות ומנהלים מקבלים הרשאה מהמועצה.';

  @override
  String get confirmPasswordLabel => 'אימות סיסמה:';

  @override
  String get signUpButton => 'יצירת חשבון';

  @override
  String get haveAccount => 'כבר יש לך חשבון? כניסה';

  @override
  String get resetPasswordTitle => 'איפוס סיסמה';

  @override
  String get resetPasswordBody =>
      'נשלח קישור לאיפוס הסיסמה לכתובת הדוא\"ל שלך.';

  @override
  String get sendResetLink => 'שלח קישור';

  @override
  String get resetLinkSent =>
      'אם קיים חשבון עם הדוא\"ל הזה, נשלח אליו קישור לאיפוס';

  @override
  String get login => 'כניסה';

  @override
  String get loginHomeHint => 'מסך הבית נקבע לפי תפקיד החשבון';

  @override
  String get roleResident => 'תושב';

  @override
  String get roleCrew => 'צוות';

  @override
  String get roleManager => 'מנהל';

  @override
  String get chooseRole => 'מי משתמש באפליקציה?';

  @override
  String get roleResidentAbout => 'דיווח על מפגעים ומעקב אחר הטיפול';

  @override
  String get roleCrewAbout => 'מסלול היום, ניווט וסגירת משימות';

  @override
  String get roleManagerAbout => 'חדר המצב, מדדים ועדיפויות';

  @override
  String get staffAccountsNote =>
      'חשבונות לצוות ולמנהלים נפתחים על ידי ההנהלה.';

  @override
  String get or => 'או';

  @override
  String get continueWithGoogle => 'המשך עם Google';

  @override
  String get googlePasswordHint =>
      'יש לך כבר סיסמה? היכנסו איתה, ואז חברו את Google באזור האישי.';

  @override
  String get googleCancelled => 'הכניסה עם Google לא הושלמה';

  @override
  String get googleUnavailable =>
      'אי אפשר להשתמש ב-Google במכשיר הזה. אפשר להיכנס עם דוא\"ל וסיסמה';

  @override
  String get accountDisabled => 'החשבון הזה מושבת. פנו להנהלה';

  @override
  String get accountHasPassword =>
      'לדוא\"ל הזה יש חשבון עם סיסמה. היכנסו איתה, ואז חברו את Google באזור האישי';

  @override
  String signedInAs(String role) {
    String _temp0 = intl.Intl.selectLogic(role, {
      'crew': 'נכנסת לחשבון צוות',
      'manager': 'נכנסת לחשבון מנהל',
      'other': 'נכנסת לחשבון תושב',
    });
    return '$_temp0';
  }

  @override
  String get menuLanguage => 'שפה';

  @override
  String get appearanceTitle => 'תצוגה';

  @override
  String get appearanceLight => 'בהיר';

  @override
  String get appearanceDark => 'כהה';

  @override
  String get appearanceSystem => 'לפי הטלפון';

  @override
  String get switchToLight => 'מעבר למצב בהיר';

  @override
  String get switchToDark => 'מעבר למצב כהה';

  @override
  String get logout => 'התנתקות';

  @override
  String get profileTitle => 'אזור אישי';

  @override
  String get profileDetailsTitle => 'הפרטים שלי';

  @override
  String get roleLabel => 'תפקיד:';

  @override
  String get nameLabel => 'שם:';

  @override
  String nameHelper(int max) {
    return 'עד $max תווים. השם מוצג רק לך';
  }

  @override
  String nameTooLong(int max) {
    return 'השם ארוך מדי: עד $max תווים';
  }

  @override
  String get saveName => 'שמור שם';

  @override
  String get nameSaved => 'השם נשמר';

  @override
  String get nameRemoved => 'השם הוסר';

  @override
  String get namePending => 'אין תשובה מהשרת. השם יישמר כשיהיה חיבור';

  @override
  String get changePasswordTitle => 'החלפת סיסמה';

  @override
  String get currentPasswordLabel => 'סיסמה נוכחית:';

  @override
  String get newPasswordLabel => 'סיסמה חדשה:';

  @override
  String get repeatNewPasswordLabel => 'חזרה על הסיסמה החדשה:';

  @override
  String get changePasswordButton => 'החלף סיסמה';

  @override
  String get passwordChanged => 'הסיסמה הוחלפה';

  @override
  String get changePasswordNote =>
      'במכשירים אחרים תידרש כניסה מחדש עם הסיסמה החדשה.';

  @override
  String get authErrorWrongCurrentPassword => 'הסיסמה הנוכחית שגויה';

  @override
  String get verifyEmailTitle => 'אימות הדוא\"ל';

  @override
  String get verifyEmailBody =>
      'אימות הכתובת שומר על הסיסמה שלך. האפליקציה עובדת גם בלי האימות.';

  @override
  String get verifyEmailButton => 'שלח קישור לאימות';

  @override
  String verifyEmailWait(int seconds) {
    return 'אפשר לשלוח שוב בעוד $seconds שניות';
  }

  @override
  String get verifyEmailSent =>
      'נשלח דוא\"ל עם קישור. פתחו את הקישור וחזרו לאפליקציה. לא הגיע? בדקו בדואר הזבל.';

  @override
  String get emailVerified => 'הדוא\"ל מאומת';

  @override
  String get connectGoogle => 'חיבור Google';

  @override
  String get connectGoogleBody =>
      'אחרי החיבור אפשר להיכנס גם עם Google. הסיסמה ממשיכה לעבוד.';

  @override
  String get googleConnected => 'Google מחובר. אפשר להיכנס איתו או עם הסיסמה';

  @override
  String get googleInUse => 'חשבון Google הזה כבר שייך לחשבון אחר';

  @override
  String get googleOtherAccount =>
      'נבחר חשבון Google אחר. בחרו את החשבון שמחובר לכאן';

  @override
  String get addPasswordTitle => 'הוספת סיסמה';

  @override
  String get addPasswordBody =>
      'לחשבון שלך אין סיסמה, והכניסה היא עם Google. אפשר להוסיף סיסמה, ו-Google ימשיך לעבוד. צריך לבחור שוב את חשבון Google.';

  @override
  String get addPasswordButton => 'בחר חשבון Google והוסף';

  @override
  String get passwordAdded => 'הסיסמה נוספה';

  @override
  String get typePothole => 'בור בכביש';

  @override
  String get typeBrokenLight => 'פנס שבור';

  @override
  String get typeWaste => 'פסולת';

  @override
  String get typeBrokenSidewalk => 'מדרכה שבורה';

  @override
  String get typeOther => 'אחר';

  @override
  String get statusReceived => 'התקבל';

  @override
  String get statusPlanned => 'מתוכנן';

  @override
  String get statusFixed => 'תוקן';

  @override
  String get typeLabel => 'סוג';

  @override
  String get severityLabel => 'חומרה';

  @override
  String get statusLabel => 'סטטוס';

  @override
  String severityValue(int level) {
    return 'חומרה $level';
  }

  @override
  String reportersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count מדווחים',
      one: 'מדווח אחד',
    );
    return '$_temp0';
  }

  @override
  String get map => 'מפה';

  @override
  String get dailyRouteTitle => 'מסלול היום';

  @override
  String routeSummary(int tasks, int km, String duration) {
    return '$tasks משימות · $km ק\"מ · $duration שעות';
  }

  @override
  String get startDrive => 'התחל נסיעה';

  @override
  String get driveModeTitle => 'מצב נסיעה';

  @override
  String get driveActive => 'פעיל';

  @override
  String captureEvery(int meters) {
    return 'מצלם כל $meters מטר';
  }

  @override
  String driveCounters(int captured, int detected) {
    return 'צולמו: $captured · זוהו: $detected';
  }

  @override
  String get captureNow => 'צלם\nעכשיו';

  @override
  String get endDrive => 'סיום נסיעה';

  @override
  String get endDriveTitle => 'לסיים את הנסיעה?';

  @override
  String get endDriveMessage =>
      'הצילום האוטומטי ייעצר. אחר כך תעברו על הממצאים, ותאשרו או תדחו כל אחד.';

  @override
  String get detectionsReviewTitle => 'תקלות שזוהו';

  @override
  String detectionCounter(int current, int total) {
    return '$current מתוך $total';
  }

  @override
  String get approve => 'אישור';

  @override
  String get reject => 'דחייה';

  @override
  String get nextDetection => 'הממצא הבא';

  @override
  String get finishAndReturn => 'סיום וחזרה למסלול';

  @override
  String get taskDetailsTitle => 'פרטי משימה';

  @override
  String get issuePhotos => 'תמונות התקלה';

  @override
  String openedDaysAgo(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'נפתח לפני $days ימים',
      two: 'נפתח לפני יומיים',
      one: 'נפתח לפני יום',
      zero: 'נפתח היום',
    );
    return '$_temp0';
  }

  @override
  String get navigateToTask => 'נווט למשימה';

  @override
  String get takeAfterPhoto => 'צלם תמונת \"אחרי\"';

  @override
  String get closingTitle => 'סגירת המשימה';

  @override
  String get closeTask => 'סגור משימה';

  @override
  String get taskNotFound => 'המשימה לא נמצאה. ייתכן שהיא נמחקה.';

  @override
  String get taskLoadError =>
      'לא ניתן לטעון את המשימה. בדוק את החיבור ונסה שוב.';

  @override
  String openedOn(String date) {
    return 'נפתח ב-$date';
  }

  @override
  String fromResidents(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'מהתושבים',
      one: 'מהתושב',
    );
    return '$_temp0';
  }

  @override
  String get originalPhoto => 'תמונה מקורית';

  @override
  String get noOriginalPhoto => 'אין תמונה מקורית לתקלה הזו';

  @override
  String get originalPhotoLoadError => 'לא ניתן לטעון את התמונה';

  @override
  String get afterPhoto => 'תמונת \"אחרי\"';

  @override
  String get retakeAfterPhoto => 'צלם שוב';

  @override
  String get closeNeedsAfterPhoto => 'כדי לסגור, צלם קודם תמונת \"אחרי\"';

  @override
  String get taskClosedSent => 'המשימה נסגרה';

  @override
  String get taskClosedPending =>
      'המשימה נסגרה. ממתין לשליחה: היא תישלח כשהחיבור יחזור';

  @override
  String get closeFailed => 'לא ניתן לסגור את המשימה. נסה שוב';

  @override
  String get taskAlreadyClosed => 'המשימה נסגרה';

  @override
  String closedOn(String date) {
    return 'נסגרה ב-$date';
  }

  @override
  String get afterPhotoCameraTitle => 'צילום תמונת \"אחרי\"';

  @override
  String get capturePhoto => 'צלם';

  @override
  String get hideGhostPhoto => 'הסתר תמונה';

  @override
  String get showGhostPhoto => 'הצג תמונה';

  @override
  String get noGhostPhoto => 'אין תמונה מקורית להשוואה';

  @override
  String get cameraPermissionDenied =>
      'אין הרשאה למצלמה. אפשר לתת אותה בהגדרות הטלפון.';

  @override
  String get cameraFailed => 'לא ניתן לפתוח את המצלמה';

  @override
  String get tryAgain => 'נסה שוב';

  @override
  String get photoProcessingFailed => 'לא ניתן היה לעבד את התמונה. צלם שוב';

  @override
  String get taskClosed => 'המשימה נסגרה (הדגמה)';

  @override
  String get cantHandleNow => 'לא ניתן לטפל כעת';

  @override
  String get newReportTitle => 'דיווח חדש';

  @override
  String get cameraPreview => 'תצוגת מצלמה\nואחר כך התמונה שצולמה';

  @override
  String get descriptionLabel => 'תיאור';

  @override
  String get editDescription => 'ערוך תיאור';

  @override
  String get locationDetected => 'המיקום זוהה';

  @override
  String get changeLocation => 'שינוי';

  @override
  String get pickLocationTitle => 'בחירת מיקום';

  @override
  String get pickLocationHint => 'הזיזו את המפה כך שהסיכה תהיה בדיוק על התקלה';

  @override
  String get confirmLocation => 'אישור המיקום';

  @override
  String get pickLocationMapLabel =>
      'מפה לבחירת מיקום. הסיכה באמצע מסמנת את מיקום התקלה.';

  @override
  String get zoomIn => 'הגדלת המפה';

  @override
  String get zoomOut => 'הקטנת המפה';

  @override
  String get reportDetailsTitle => 'פרטי התקלה';

  @override
  String get sendReport => 'שלח דיווח';

  @override
  String get reportSent => 'הדיווח נשלח (הדגמה)';

  @override
  String get myReportsTitle => 'הדיווחים שלי';

  @override
  String get reportActionsTooltip => 'פעולות על הדיווח';

  @override
  String get editAction => 'עריכה';

  @override
  String get deleteAction => 'מחיקה';

  @override
  String get deleteReportTitle => 'למחוק את הדיווח?';

  @override
  String get deleteReportMessage => 'הדיווח יוסר מהרשימה שלך.';

  @override
  String get cancel => 'ביטול';

  @override
  String get undo => 'שחזר';

  @override
  String get reportDeleted => 'הדיווח נמחק';

  @override
  String get changesSaved => 'השינויים נשמרו';

  @override
  String get reportLockedTooltip => 'אי אפשר לשנות: הצוות כבר מטפל בדיווח';

  @override
  String get editReportTitle => 'עריכת דיווח';

  @override
  String get saveChanges => 'שמור שינויים';

  @override
  String get fixedFieldsHint =>
      'את התמונה והמיקום אי אפשר לשנות. אם הם שגויים, שלחו דיווח חדש.';

  @override
  String get dashboardTitle => 'חדר מצב';

  @override
  String get metricOpen => 'פתוחות';

  @override
  String get tabLiveMap => 'מפה חיה';

  @override
  String get tabStatus => 'סטטוס ומשימות';

  @override
  String get tabMetrics => 'מדדים';

  @override
  String get issuesLoadError => 'לא ניתן לטעון את התקלות. בדוק את החיבור.';

  @override
  String filterChipLabel(String label, String value) {
    return '$label: $value';
  }

  @override
  String get filterAll => 'הכול';

  @override
  String severityAtLeast(int level) {
    return '$level ומעלה';
  }

  @override
  String get statusOpen => 'פתוחות';

  @override
  String get noIssuesYet => 'אין עדיין תקלות';

  @override
  String get noMatchingIssues => 'אין תקלות מתאימות';

  @override
  String get clearFilter => 'נקה סינון';

  @override
  String issuesShown(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count תקלות',
      one: 'תקלה אחת',
    );
    return '$_temp0';
  }

  @override
  String get urgentBadge => 'דחופה';

  @override
  String get markUrgentAction => 'סמן כדחופה';

  @override
  String get cancelUrgentAction => 'בטל דחופה';

  @override
  String get markedUrgent => 'התקלה סומנה כדחופה';

  @override
  String get urgentCancelled => 'סימון הדחופה בוטל';

  @override
  String get urgentFailed => 'לא ניתן לעדכן. נסה שוב';

  @override
  String get sectionPlanned => 'מתוכננות';

  @override
  String get sectionPlannedHint =>
      'המנהל אישר אותן לטיפול. זה לא תאריך: את סדר העבודה קובע מסלול היום.';

  @override
  String get sectionReceived => 'התקבלו וטרם תוכננו';

  @override
  String get sectionReceivedHint =>
      'גם תקלות שטרם תוכננו יכולות להופיע במסלול היום.';

  @override
  String get noPlanned => 'אין תקלות מתוכננות';

  @override
  String get noRecentlyFixed => 'לא תוקנו תקלות ב-7 הימים האחרונים';

  @override
  String get noReceived => 'אין תקלות שממתינות לתכנון';

  @override
  String get markPlannedAction => 'סמן כמתוכננת';

  @override
  String get unplanAction => 'החזר ל\"התקבל\"';

  @override
  String get markedPlanned => 'התקלה סומנה כמתוכננת';

  @override
  String get unplanned => 'התקלה חזרה לסטטוס \"התקבל\"';

  @override
  String get updateWaiting => 'השינוי נשמר בטלפון, ויישלח כשהחיבור יחזור';

  @override
  String get issueClosedMeanwhile => 'התקלה כבר נסגרה, ולכן השינוי לא נשמר';

  @override
  String get trendTitle => 'נפתחו ותוקנו ב-7 הימים האחרונים';

  @override
  String trendOpened(int count) {
    return 'נפתחו: $count';
  }

  @override
  String trendFixed(int count) {
    return 'תוקנו: $count';
  }

  @override
  String trendDay(String day, int opened, int fixed) {
    return '$day: נפתחו $opened, תוקנו $fixed';
  }

  @override
  String get metricUrgent => 'דחופות';

  @override
  String get metricFixed7Days => 'תוקנו ב-7 הימים האחרונים';

  @override
  String get metricAvgWaiting => 'ימי המתנה בממוצע';

  @override
  String get openByTypeTitle => 'תקלות פתוחות לפי סוג';

  @override
  String get takePhoto => 'צלם תמונה';

  @override
  String get takePhotoHint =>
      'צלמו את התקלה. פנים ולוחיות רישוי מטושטשות במכשיר לפני השמירה והשליחה.';

  @override
  String get retakePhoto => 'צלם שוב';

  @override
  String get processingPhoto => 'מטשטש ודוחס את התמונה…';

  @override
  String get classifyingPhoto => 'ה-AI מזהה את התקלה…';

  @override
  String get aiUnsure => 'ה-AI לא בטוח (?). בדקו את הסוג.';

  @override
  String get aiManual => 'ה-AI לא זיהה בביטחון. בחרו סוג.';

  @override
  String get aiNoIssue => 'לא זוהתה תקלה בתמונה. צלמו שוב או בחרו סוג.';

  @override
  String get aiUnavailable =>
      'הסיווג האוטומטי אינו זמין כרגע. בחרו סוג, והדיווח יישלח כ\"ממתין לסיווג\".';

  @override
  String get severityOptional => 'חומרה (לא חובה)';

  @override
  String get severityLowest => '1 = פגם קל';

  @override
  String get severityHighest => '5 = סכנה מיידית';

  @override
  String get chooseType => 'בחרו סוג תקלה';

  @override
  String get locating => 'מאתר מיקום…';

  @override
  String get locationFromMap => 'המיקום נבחר על המפה';

  @override
  String locationLowAccuracy(int meters) {
    return 'המיקום לא מדויק (±$meters מ\'). כדאי לבדוק על המפה.';
  }

  @override
  String get locationOff =>
      'שירותי המיקום כבויים. הפעילו אותם או סמנו את המיקום על המפה.';

  @override
  String get locationDenied => 'אין הרשאת מיקום. סמנו את המיקום על המפה.';

  @override
  String get locationDeniedForever =>
      'הרשאת המיקום חסומה. אפשר לאשר אותה בהגדרות, או לסמן את המיקום על המפה.';

  @override
  String get locationUnavailable =>
      'לא התקבל מיקום. נסו שוב או סמנו את המיקום על המפה.';

  @override
  String get chooseOnMap => 'בחירה על המפה';

  @override
  String get openSettings => 'פתח הגדרות';

  @override
  String get sending => 'שולח…';

  @override
  String get reportSentTitle => 'הדיווח נשלח. תודה!';

  @override
  String get reportSavedOffline => 'הדיווח נשמר במכשיר, ויישלח כשהחיבור יחזור.';

  @override
  String get reportJoinedTitle => 'התקלה כבר מטופלת';

  @override
  String reportJoinedText(String status, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'דיווחו עליה $count תושבים.',
      two: 'דיווחו עליה שני תושבים.',
      one: 'דיווח עליה תושב אחד.',
    );
    return 'צירפנו את הדיווח שלך לתקלה קיימת. סטטוס: $status. $_temp0';
  }

  @override
  String get reportRepeatedTitle => 'כבר דיווחת על התקלה הזו';

  @override
  String reportRepeatedText(String status, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'דיווחו עליה $count תושבים.',
      two: 'דיווחו עליה שני תושבים.',
      one: 'דיווח עליה תושב אחד.',
    );
    return 'שמרנו גם את הדיווח החדש. סטטוס: $status. $_temp0';
  }

  @override
  String get sendFailed => 'השליחה נכשלה. נסו שוב.';

  @override
  String get photoOfReport => 'תמונת הדיווח (מטושטשת)';

  @override
  String get noReportsYet => 'עדיין אין לך דיווחים.';

  @override
  String get reportsLoadError =>
      'לא ניתן לטעון את הדיווחים. בדקו את החיבור ונסו שוב.';

  @override
  String get waitingToSend => 'ממתין לשליחה';

  @override
  String routeTotals(int tasks, String km, String duration) {
    return '$tasks משימות · $km ק\"מ · $duration שעות';
  }

  @override
  String get refreshRoute => 'רענון המסלול';

  @override
  String get routeFromDepot =>
      'אין מיקום נוכחי בכפר, ולכן המסלול מחושב ממחסן המועצה.';

  @override
  String get noOpenTasks => 'אין משימות פתוחות';

  @override
  String get mapLoadFailed => 'המפה לא נטענה. הרשימה למטה מעודכנת.';

  @override
  String get routeStartLabel => 'נקודת המוצא';

  @override
  String navigationUnavailable(String coordinates) {
    return 'לא נמצא יישום ניווט. הקואורדינטות: $coordinates';
  }

  @override
  String get copyCoordinates => 'העתק';

  @override
  String priorityTotal(int score) {
    return 'עדיפות $score:';
  }

  @override
  String priorityPoints(int points) {
    return '($points)';
  }

  @override
  String prioritySeverity(int severity) {
    return 'חומרה $severity';
  }

  @override
  String priorityWaiting(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days ימים',
      one: 'יום אחד',
    );
    return 'ממתינה $_temp0';
  }

  @override
  String priorityNearSchool(int meters) {
    return '$meters מ\' מבית ספר';
  }

  @override
  String priorityNearKindergarten(int meters) {
    return '$meters מ\' מגן ילדים';
  }

  @override
  String priorityNearClinic(int meters) {
    return '$meters מ\' ממרפאה או בית חולים';
  }

  @override
  String priorityNearWorship(int meters) {
    return '$meters מ\' ממקום תפילה';
  }

  @override
  String get priorityRain => 'גשם מחר';

  @override
  String get weatherDataCredit => 'נתוני מזג אוויר: Open-Meteo.com';

  @override
  String get detailsAfterPhoto => 'יתמלאו אחרי הצילום.';

  @override
  String get locationTitle => 'מיקום';

  @override
  String get locationAfterPhoto => 'יתמלא אחרי הצילום.';

  @override
  String get photoBlurBadge => 'טשטוש פנים ולוחיות במכשיר';

  @override
  String dateToday(String time) {
    return 'היום, $time';
  }

  @override
  String dateYesterday(String time) {
    return 'אתמול, $time';
  }

  @override
  String dateAndTime(String date, String time) {
    return '$date, $time';
  }

  @override
  String get descriptionRequired =>
      'לסוג \"אחר\" צריך לכתוב תיאור קצר של התקלה.';

  @override
  String get chooseFromGallery => 'בחירה מהגלריה';

  @override
  String get addPhotoTitle => 'עוד תמונות (לא חובה)';

  @override
  String photosCount(int count, int max) {
    return '$count מתוך $max תמונות';
  }

  @override
  String get mainPhotoHint => 'ה-AI בודק רק את התמונה הראשית.';

  @override
  String get takeAnotherPhoto => 'צילום';

  @override
  String get galleryButton => 'גלריה';

  @override
  String get takeAnotherPhotoLabel => 'צילום תמונה נוספת';

  @override
  String get galleryButtonLabel => 'הוספת תמונה מהגלריה';

  @override
  String extraPhoto(int number) {
    return 'תמונה $number';
  }

  @override
  String get makeMainPhoto => 'הפיכה לראשית';

  @override
  String get removePhoto => 'הסרת התמונה';

  @override
  String get galleryFailed => 'לא ניתן לפתוח את הגלריה. נסו שוב.';

  @override
  String get oldPhotoTitle => 'הבעיה עדיין שם?';

  @override
  String oldPhotoDate(String date) {
    return 'התמונה צולמה ב-$date.';
  }

  @override
  String get oldPhotoNoDate => 'לא ידוע מתי צולמה התמונה.';

  @override
  String get oldPhotoYes => 'כן, עדיין שם';

  @override
  String get oldPhotoNo => 'לא';

  @override
  String get sendAnywayTitle => 'ה-AI לא זיהה תקלה בתמונה. לשלוח בכל זאת?';

  @override
  String get sendAnywayText => 'אם יש תקלה, אפשר לשלוח. הצוות יבדוק.';

  @override
  String get sendAnyway => 'שליחה בכל זאת';

  @override
  String get backToReport => 'חזרה לדיווח';

  @override
  String get locationFromPhoto => 'המיקום נלקח מהתמונה';

  @override
  String get confirmPlaceNotice =>
      'בחרתם תמונה מהגלריה. לפני השליחה, אשרו במפה איפה התקלה.';

  @override
  String get confirmPlaceButton => 'אישור המקום במפה';

  @override
  String photoOf(int index, int total) {
    return 'תמונה $index מתוך $total';
  }

  @override
  String get previousPhoto => 'התמונה הקודמת';

  @override
  String get nextPhoto => 'התמונה הבאה';

  @override
  String get staffTitle => 'עובדים';

  @override
  String get staffEmpty => 'עוד אין עובדים. אפשר להוסיף את הראשון.';

  @override
  String get staffLoadError => 'לא הצלחנו לטעון את רשימת העובדים.';

  @override
  String get staffAdd => 'הוספת עובד';

  @override
  String get staffActive => 'פעיל';

  @override
  String get staffRemoved => 'הוסר';

  @override
  String get staffRemove => 'הסרת העובד';

  @override
  String get staffRestore => 'החזרת העובד';

  @override
  String get staffWaiting => 'ממתין לאישור מהשרת…';

  @override
  String staffRemoveTitle(String name) {
    return 'להסיר את $name?';
  }

  @override
  String get staffRemoveText =>
      'הגישה תיחסם מיד, גם אחרי איפוס סיסמה. מה שכבר נעשה נשמר, ואפשר להחזיר את הגישה בכל עת.';

  @override
  String staffRemovedDone(String name) {
    return 'הגישה של $name נחסמה.';
  }

  @override
  String staffRestoredDone(String name) {
    return 'הגישה של $name הוחזרה.';
  }

  @override
  String get staffCodeLabel => 'קוד עובד:';

  @override
  String staffAddedOn(String date) {
    return 'נוסף ב-$date';
  }

  @override
  String get staffNameLabel => 'שם מלא:';

  @override
  String get staffNameRequired => 'יש להזין שם מלא';

  @override
  String get staffEmailOptional => 'דוא\"ל (לא חובה):';

  @override
  String get staffEmailRepeat => 'הדוא\"ל שוב:';

  @override
  String get staffEmailsDiffer => 'שתי הכתובות אינן זהות';

  @override
  String get staffNoEmailNote =>
      'בלי דוא\"ל אי אפשר לשחזר סיסמה שנשכחה, עד שהעובד יוסיף כתובת באזור האישי.';

  @override
  String get staffNeedsConnection => 'להוספת עובד צריך חיבור לאינטרנט.';

  @override
  String get staffCreate => 'יצירת החשבון';

  @override
  String get staffTryAgain => 'ניסיון נוסף';

  @override
  String staffCreatedTitle(String name) {
    return 'החשבון של $name מוכן';
  }

  @override
  String get staffPasswordOnce =>
      'הסיסמה מוצגת רק עכשיו, ואי אפשר להציג אותה שוב. מסרו אותה לעובד לפני שסוגרים את המסך.';

  @override
  String get staffFirstPasswordLabel => 'סיסמה ראשונה:';

  @override
  String get copy => 'העתקה';

  @override
  String get share => 'שיתוף';

  @override
  String get copied => 'הועתק';

  @override
  String staffShareText(String code, String password, String role) {
    return 'כניסה ל-CityLens AI\nקוד עובד: $code\nסיסמה ראשונה: $password\nבאפליקציה בוחרים \"$role\", ונכנסים עם הקוד והסיסמה.';
  }

  @override
  String get done => 'סיום';

  @override
  String get staffCloseTitle => 'הסיסמה נמסרה לעובד?';

  @override
  String get staffCloseText => 'אחרי סגירת המסך אי אפשר לראות אותה שוב.';

  @override
  String get staffCloseYes => 'כן, לסגור';

  @override
  String get staffErrorEmailInUse =>
      'הכתובת הזו שייכת לחשבון אחר. החשבון ההוא לא השתנה. בחרו כתובת אחרת, או המשיכו בלי דוא\"ל.';

  @override
  String get staffErrorNotCreated =>
      'החשבון לא נוצר, ולא נשאר ממנו דבר. אפשר לנסות שוב.';

  @override
  String get staffErrorUnfinished =>
      'החיבור נותק באמצע, ולא ידוע אם החשבון הושלם. נסו שוב כדי להמשיך מאותו מקום. עד אז אין לו גישה של צוות.';

  @override
  String get staffErrorNotAllowed =>
      'הפעולה לא אושרה. ודאו שנכנסתם בחשבון של מנהל.';

  @override
  String get staffErrorNetwork =>
      'השרת לא ענה, ולכן שום דבר לא אושר. בדקו את החיבור ונסו שוב.';

  @override
  String get staffLoginLabel => 'קוד עובד או דוא\"ל:';

  @override
  String get staffLoginRequired => 'יש להזין קוד עובד או דוא\"ל';

  @override
  String get staffLoginInvalid => 'זה לא נראה כמו קוד עובד (8 תווים) או דוא\"ל';

  @override
  String get staffLoginError => 'הקוד, הדוא\"ל או הסיסמה שגויים';

  @override
  String get staffResetBody =>
      'הזינו קוד עובד או דוא\"ל, ונשלח קישור לאיפוס הסיסמה.';

  @override
  String get staffResetSent =>
      'אם יש לחשבון הזה דוא\"ל, נשלח אליו קישור. אם לא מגיע דבר, פנו למנהל.';

  @override
  String get firstPasswordTitle => 'כדאי להחליף את הסיסמה';

  @override
  String get firstPasswordText =>
      'נכנסתם עם הסיסמה הראשונה, שגם המנהל ראה. סיסמה שרק אתם מכירים שומרת טוב יותר על החשבון.';

  @override
  String get firstPasswordChange => 'החלפה עכשיו';

  @override
  String get firstPasswordKeep => 'להשאיר את הסיסמה הזו';

  @override
  String get removedAccountTitle => 'החשבון אינו פעיל';

  @override
  String get removedAccountText =>
      'המנהל הסיר את הגישה של החשבון הזה. אם זו טעות, פנו למנהל.';

  @override
  String get noEmailYet => 'אין דוא\"ל בחשבון';

  @override
  String get changeEmailTitle => 'החלפת דוא\"ל';

  @override
  String get addEmailTitle => 'הוספת דוא\"ל';

  @override
  String get changeEmailText =>
      'נשלח קישור לכתובת החדשה, והיא תיכנס לתוקף רק אחרי שתפתחו אותו. אחר כך ייתכן שתצטרכו להיכנס שוב. קוד העובד לא משתנה.';

  @override
  String get newEmailLabel => 'דוא\"ל חדש:';

  @override
  String get changeEmailButton => 'שליחת קישור';

  @override
  String changeEmailWaiting(String email) {
    return 'ממתין לאישור: $email. פתחו את הקישור שנשלח לכתובת הזו.';
  }

  @override
  String get sameEmail => 'זו כבר הכתובת של החשבון';

  @override
  String nameHelperStaff(int max) {
    return 'עד $max תווים. גם המנהל רואה את השם';
  }

  @override
  String get driveSafety => 'הנהג לא נוגע בטלפון בזמן נהיגה.';

  @override
  String driveChecking(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count תמונות מחכות לבדיקה של ה-AI…',
      one: 'ה-AI בודק תמונה אחת…',
    );
    return '$_temp0';
  }

  @override
  String get driveFound => 'נמצאה תקלה בתמונה האחרונה.';

  @override
  String get driveNoIssue => 'לא נמצאה תקלה בתמונה האחרונה. היא נמחקה.';

  @override
  String driveNoAnswer(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ה-AI לא ענה על $count תמונות. הן מחכות.',
      one: 'ה-AI לא ענה על תמונה אחת. היא מחכה.',
    );
    return '$_temp0';
  }

  @override
  String get drivePhotoNotUsed => 'התמונה האחרונה לא נשמרה. צלמו שוב.';

  @override
  String get driveMoving =>
      'הרכב בתנועה: התמונות מצולמות לבד. צילום ידני אפשרי רק בעמידה.';

  @override
  String get driveNoSignal => 'אין מיקום. מחכים לאות GPS…';

  @override
  String get driveLocationOff =>
      'שירותי המיקום כבויים. בלי מיקום אי אפשר לצלם.';

  @override
  String get driveLocationDenied => 'אין הרשאת מיקום. בלי מיקום אי אפשר לצלם.';

  @override
  String get driveCameraOpening => 'המצלמה נפתחת…';

  @override
  String get driveWaitingForAi => 'יותר מדי תמונות מחכות ל-AI.';

  @override
  String driveDailyLimit(int max) {
    return 'צולמו היום $max תמונות בטלפון הזה, וזה המקסימום ליום. אפשר להמשיך מחר.';
  }

  @override
  String get driveAiQuota =>
      'המכסה החינמית של ה-AI נגמרה לעכשיו. הצילום נעצר, והתמונות שלא נבדקו מחכות.';

  @override
  String get checkAgain => 'בדיקה נוספת';

  @override
  String get deleteWaitingPhotos => 'מחיקת התמונות שלא נבדקו';

  @override
  String get waitingPhotosDeleted => 'התמונות שלא נבדקו נמחקו';

  @override
  String get noFindings => 'אין ממצאים לאישור';

  @override
  String get noFindingsText => 'תקלות שה-AI ימצא בתמונות מהרכב יחכו כאן.';

  @override
  String get findingUnsure => 'ה-AI לא בטוח. בדקו היטב לפני האישור.';

  @override
  String get findingAlreadyKnown =>
      'כבר ידוע: יש כאן תקלה פתוחה מאותו סוג. האישור יצורף אליה.';

  @override
  String get findingNeedsPlace =>
      'המיקום חסר או לא מדויק. בחרו אותו במפה לפני האישור.';

  @override
  String get findingOpenedIssue => 'הממצא אושר ונפתחה תקלה חדשה';

  @override
  String get findingJoinedIssue => 'הממצא אושר וצורף לתקלה קיימת';

  @override
  String get findingRejected => 'הממצא נדחה והתמונה נמחקה';

  @override
  String get findingNotSaved => 'לא הצלחנו לשמור. הממצא עדיין מחכה, נסו שוב.';

  @override
  String findingsWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count תמונות מחכות לאישור',
      one: 'תמונה אחת מחכה לאישור',
    );
    return '$_temp0';
  }

  @override
  String get drivePaused => 'מושהה';

  @override
  String driveSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count תמונות נמחקו בלי בדיקה, כי ה-AI לא הספיק.',
      one: 'תמונה אחת נמחקה בלי בדיקה, כי ה-AI לא הספיק.',
    );
    return '$_temp0';
  }

  @override
  String get correctFinding => 'תיקון סוג וחומרה';

  @override
  String get findingCorrected => 'תוקן על ידך';

  @override
  String findingsKept(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other:
          'תמונות שלא עברת עליהן נשמרות רק בטלפון הזה, מטושטשות, ונמחקות אחרי $days ימים.',
    );
    return '$_temp0';
  }

  @override
  String get findingsNotKept =>
      'לא ניתן לשמור את התמונות בטלפון. כדאי לעבור עליהן לפני סגירת האפליקציה.';

  @override
  String get logoutDeletesTitle => 'להתנתק ולמחוק את התמונות?';

  @override
  String logoutDeletesMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count תמונות מהנסיעה עוד מחכות לאישור. ההתנתקות תמחק אותן מהטלפון, ואי אפשר לשחזר.',
      one: 'תמונה אחת מהנסיעה עוד מחכה לאישור. ההתנתקות תמחק אותה מהטלפון, ואי אפשר לשחזר.',
    );
    return '$_temp0';
  }

  @override
  String get logoutAndDelete => 'התנתקות ומחיקה';

  @override
  String get reportFixedTooltip => 'אי אפשר לשנות: התקלה כבר תוקנה';

  @override
  String get reportTypeLocked =>
      'אי אפשר לשנות את הסוג, כי ייתכן שיש עוד דיווחים על התקלה הזו. אפשר לשנות את התיאור.';

  @override
  String get changesNotSaved => 'השינויים לא נשמרו. בדקו את החיבור ונסו שוב.';

  @override
  String get villageMapTitle => 'מפת הכפר';

  @override
  String get noOpenIssues => 'אין תקלות פתוחות בכפר';

  @override
  String openIssuesShown(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count תקלות פתוחות',
      one: 'תקלה פתוחה אחת',
    );
    return '$_temp0';
  }

  @override
  String get seeItToo => 'גם אני רואה את זה';

  @override
  String get alreadyReported => 'כבר דיווחת';

  @override
  String get meTooLabel => 'גם אני';

  @override
  String get seenCounted => 'תודה! נספרת, והתקלה נוספה ל\"הדיווחים שלי\".';

  @override
  String get seenClosed => 'התקלה כבר תוקנה, ולכן לא נספרת.';

  @override
  String get seenNotConfirmed =>
      'לא קיבלנו אישור מהשרת. בדקו את החיבור ונסו שוב.';

  @override
  String fixedDaysAgo(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'תוקן לפני $days ימים',
      two: 'תוקן לפני יומיים',
      one: 'תוקן אתמול',
      zero: 'תוקן היום',
    );
    return '$_temp0';
  }

  @override
  String get beforeLabel => 'לפני';

  @override
  String get afterLabel => 'אחרי';

  @override
  String get beforeAfterHint => 'הזיזו את המחוון כדי להשוות בין לפני לאחרי';

  @override
  String beforeAfterValue(int percent) {
    return '$percent% מהתמונה: לפני';
  }

  @override
  String get beforeAfterUnavailable =>
      'לא ניתן להציג את התמונות לפני ואחרי. ייתכן שאין חיבור, או שאין תמונות להשוואה.';

  @override
  String statusNewsOne(String type, String status) {
    return 'עדכון בדיווח שלך: $type. הסטטוס עכשיו: $status';
  }

  @override
  String statusNewsMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count דיווחים שלך התעדכנו',
      two: 'שני דיווחים שלך התעדכנו',
    );
    return '$_temp0';
  }

  @override
  String statusNewsOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'הצגת הדיווחים',
      one: 'הצגת הדיווח',
    );
    return '$_temp0';
  }

  @override
  String get coverageTitle => 'מפת כיסוי';

  @override
  String get coverageSubtitle => 'אילו אזורים נסרקו בנסיעות, ומתי';

  @override
  String coverageRecent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count אזורים',
      one: 'אזור אחד',
    );
    return 'נסרק ב-7 הימים האחרונים: $_temp0';
  }

  @override
  String coverageAging(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count אזורים',
      one: 'אזור אחד',
    );
    return 'נסרק לפני 8 עד 14 ימים: $_temp0';
  }

  @override
  String coverageOld(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count אזורים',
      one: 'אזור אחד',
    );
    return 'נסרק לפני יותר מ-14 ימים: $_temp0';
  }

  @override
  String get coverageNever => 'אזור בלי סימון עוד לא נסרק.';

  @override
  String get coverageEmpty =>
      'עוד לא נסרק אף אזור. האזורים יופיעו כאן אחרי נסיעה של הצוות במצב נסיעה.';

  @override
  String get coverageLoadError => 'לא ניתן לטעון את מפת הכיסוי.';

  @override
  String get repairChecking => 'ה-AI בודק את התיקון…';

  @override
  String get repairCheckingHint =>
      'עד 10 שניות. בלי תשובה, המשימה נסגרת כרגיל.';

  @override
  String get repairNotFixedTitle => 'לפי ה-AI, התקלה עוד לא תוקנה';

  @override
  String get repairUnsureTitle => 'ה-AI לא בטוח שהתקלה תוקנה';

  @override
  String get repairWarningText =>
      'ה-AI יכול לטעות, וההחלטה שלך. אפשר לחזור למשימה, או לבחור סיבה ולסגור.';

  @override
  String get repairReasonNotVisible =>
      'התיקון לא נראה בתמונה בגלל זווית או תאורה';

  @override
  String get repairReasonTemporary => 'תיקון זמני';

  @override
  String get repairReasonOriginal => 'התמונה המקורית לא מתאימה';

  @override
  String get repairReasonOther => 'אחר';

  @override
  String get repairBack => 'חזרה למשימה';

  @override
  String get repairCloseAnyway => 'סגירה בכל זאת';

  @override
  String get repairCheckTitle => 'בדיקת התיקון ב-AI';

  @override
  String get repairResultFixed => 'תוקן';

  @override
  String get repairResultNotFixed => 'לא תוקן';

  @override
  String get repairResultUnsure => 'לא בטוח';

  @override
  String get repairNotVerified => 'לא אומת. המשימה נסגרה בלי תשובה מה-AI.';

  @override
  String repairConfidence(String result, int percent) {
    return '$result (ביטחון $percent%)';
  }

  @override
  String repairClosedBecause(String reason) {
    return 'נסגרה בכל זאת. הסיבה: $reason';
  }

  @override
  String get repairNewPhotoUnchecked =>
      'זו התשובה על תמונה קודמת. התמונה האחרונה לא נבדקה.';

  @override
  String get repairLoadError => 'לא ניתן לטעון את תוצאת הבדיקה.';

  @override
  String get problemAction => 'לא ניתן לטפל כעת';

  @override
  String get problemTitle => 'למה לא ניתן לטפל כעת?';

  @override
  String get problemHint => 'המשימה תצא מהמסלול עד שהמנהל יחליט.';

  @override
  String get problemMissingMaterials => 'חסרים חומרים';

  @override
  String get problemContractor => 'נדרש קבלן';

  @override
  String get problemSafety => 'מפגע בטיחותי';

  @override
  String get problemWrongPlace => 'המיקום שגוי';

  @override
  String get problemNotFound => 'לא נמצאה תקלה';

  @override
  String get problemOther => 'אחר';

  @override
  String get problemText => 'מה הבעיה?';

  @override
  String get problemAddPhoto => 'הוסף תמונה (לא חובה)';

  @override
  String get problemPhoto => 'תמונת הבעיה';

  @override
  String get problemSend => 'שלח למנהל';

  @override
  String get problemSent => 'הבעיה נשלחה למנהל';

  @override
  String get problemAlreadyReported =>
      'כבר דווחה בעיה במשימה הזו, והיא ממתינה להחלטת המנהל';

  @override
  String get problemWaiting => 'המשימה מחוץ למסלול וממתינה להחלטת המנהל';

  @override
  String problemPostponedTo(String date) {
    return 'המשימה נדחתה ותחזור למסלול ב-$date';
  }

  @override
  String get problemByYou => 'דיווחת בעצמך';

  @override
  String get problemDecide => 'קבל החלטה';

  @override
  String get problemsLoadError => 'לא ניתן לטעון את המשימות שממתינות להחלטה';

  @override
  String get sectionNeedsDecision => 'דורשות החלטה';

  @override
  String get sectionNeedsDecisionHint =>
      'הצוות לא יכול היה לטפל בהן. הן מחוץ למסלול עד להחלטה שלך.';

  @override
  String get decisionRoute => 'החזר למסלול עכשיו';

  @override
  String get decisionRouteDone => 'המשימה חזרה למסלול';

  @override
  String get decisionPostpone => 'דחה לתאריך';

  @override
  String get decisionPostponeTitle => 'מתי המשימה תחזור למסלול?';

  @override
  String get decisionNoRepair => 'סגור ללא תיקון';

  @override
  String get decisionNoRepairTitle => 'לסגור ללא תיקון?';

  @override
  String get decisionNoRepairText =>
      'התקלה תיסגר ולא תיספר כתיקון. התושבים יראו \"נבדק, אין צורך בתיקון\". אי אפשר לבטל את הסגירה.';

  @override
  String get decisionNoRepairConfirm => 'סגור';

  @override
  String get decisionNoRepairDone => 'התקלה נסגרה ללא תיקון';

  @override
  String get decisionNotConfirmed =>
      'ההחלטה לא אושרה בשרת. בדוק את החיבור ונסה שוב';

  @override
  String get decisionChangedMeanwhile =>
      'המצב השתנה בינתיים, וההחלטה לא נשמרה. בדוק את הרשימה';

  @override
  String get statusNoRepair => 'נבדק, אין צורך בתיקון';

  @override
  String get reportNoRepairTooltip => 'אי אפשר לשנות: התקלה נבדקה ונסגרה';

  @override
  String routeLeftOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count משימות מחוץ למסלול בגלל בעיות שדווחו',
      one: 'משימה אחת מחוץ למסלול בגלל בעיה שדווחה',
    );
    return '$_temp0';
  }

  @override
  String get deleteAccountTitle => 'מחיקת החשבון';

  @override
  String get deleteAccountOpen => 'מחיקת החשבון שלי';

  @override
  String get staffAccountClosedByManagement =>
      'חשבון של צוות או של מנהל נסגר רק על ידי ההנהלה. פנו למנהל המחלקה.';

  @override
  String get deletedTitle => 'מה נמחק';

  @override
  String get deletedAccount =>
      'החשבון: הדוא\"ל, השם, הסיסמה והרשימה של \"גם אני רואה את זה\"';

  @override
  String get deletedTexts => 'הטקסט שכתבתם בדיווחים שלכם';

  @override
  String get deletedPhone =>
      'מה שהאפליקציה שמרה עליכם בטלפון הזה, כולל דיווחים שעוד לא נשלחו';

  @override
  String get keptTitle => 'מה נשאר';

  @override
  String get keptIssues =>
      'התקלות שדיווחתם עליהן, עם המיקום, הסוג והתמונות המטושטשות';

  @override
  String get keptCount => 'מספר המדווחים על כל תקלה';

  @override
  String get keptWhy =>
      'הכפר צריך אותם כדי לתקן. השם והדוא\"ל שלכם לא מופיעים בהם.';

  @override
  String deleteUnsentWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count דיווחים עוד לא נשלחו. אם תמחקו את החשבון עכשיו, הם עלולים להימחק. כדי לשלוח אותם, חזרו וחכו לחיבור.',
      one: 'דיווח אחד עוד לא נשלח. אם תמחקו את החשבון עכשיו, הוא עלול להימחק. כדי לשלוח אותו, חזרו וחכו לחיבור.',
    );
    return '$_temp0';
  }

  @override
  String get confirmIdentityTitle => 'אימות לפני המחיקה';

  @override
  String get confirmWithGoogle =>
      'כדי להמשיך, בחרו שוב את חשבון Google המחובר.';

  @override
  String get deleteAccountButton => 'המשך למחיקה';

  @override
  String get deleteAccountConfirmTitle => 'למחוק את החשבון לתמיד?';

  @override
  String get deleteAccountConfirmBody =>
      'אי אפשר לבטל את המחיקה או לשחזר את החשבון.';

  @override
  String get deleteAccountConfirm => 'מחיקה לתמיד';

  @override
  String get accountDeleted => 'החשבון נמחק';

  @override
  String get deletionUnfinished =>
      'המחיקה התחילה ולא הסתיימה. בדקו את החיבור ומחקו שוב.';

  @override
  String get identityExpired => 'עבר יותר מדי זמן. אמתו שוב והמשיכו.';

  @override
  String get shiftStartTitle => 'פתיחת משמרת';

  @override
  String get startShift => 'התחל משמרת';

  @override
  String get endShift => 'סיום משמרת';

  @override
  String get endShiftTitle => 'לסיים את המשמרת?';

  @override
  String get endShiftMessage =>
      'משימות פתוחות יישארו במסלול. הסימונים של מה שנלקח יימחקו.';

  @override
  String get shiftOnlyOnPhone =>
      'המשמרת נשמרת רק בטלפון הזה, ואינה רישום של שעות עבודה.';

  @override
  String get shiftTasks => 'משימות';

  @override
  String get shiftUrgent => 'דחופות';

  @override
  String get shiftKm => 'ק\"מ (משוער)';

  @override
  String get shiftHours => 'שעות (משוער)';

  @override
  String get routeMayBeOld =>
      'אין חיבור. זה המסלול האחרון שנטען, ואולי הוא אינו מעודכן.';

  @override
  String get noSavedTasks => 'אין חיבור, ובטלפון אין משימות שמורות.';

  @override
  String get materialsTitle => 'מה לקחת';

  @override
  String get materialsEstimate =>
      'הכמויות הן הערכה. סמנו מה כבר נלקח. כלי עבודה, למשל סולם, אינם ברשימה.';

  @override
  String materialForTasks(String type, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ל-$count משימות',
      one: 'למשימה אחת',
    );
    return '$_temp0: $type';
  }

  @override
  String materialsOther(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'ל-$count משימות מסוג \"אחר\" אין רשימת חומרים. כדאי לבדוק את פרטי המשימות.',
      one: 'למשימה אחת מסוג \"אחר\" אין רשימת חומרים. כדאי לבדוק את פרטי המשימה.',
    );
    return '$_temp0';
  }

  @override
  String unitBag25kg(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count שקים של 25 ק\"ג',
      one: 'שק אחד של 25 ק\"ג',
    );
    return '$_temp0';
  }

  @override
  String unitLitre(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ליטר',
      one: 'ליטר אחד',
    );
    return '$_temp0';
  }

  @override
  String unitPiece(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count יחידות',
      one: 'יחידה אחת',
    );
    return '$_temp0';
  }

  @override
  String unitPair(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count זוגות',
      one: 'זוג אחד',
    );
    return '$_temp0';
  }

  @override
  String get materialColdAsphalt => 'אספלט קר';

  @override
  String get materialBitumenPrimer => 'פריימר ביטומני';

  @override
  String get materialStreetBulb => 'נורה לפנס רחוב';

  @override
  String get materialLampFuse => 'נתיך לפנס רחוב';

  @override
  String get materialWasteBags => 'שקי פסולת חזקים';

  @override
  String get materialDisposableGloves => 'כפפות חד-פעמיות';

  @override
  String get materialPavingStones => 'אבנים משתלבות';

  @override
  String get materialBeddingSand => 'חול למצע';

  @override
  String get materialConcreteMix => 'תערובת בטון יבשה';

  @override
  String get metricsNowTitle => 'עכשיו';

  @override
  String get metricsPeriodTitle => 'לתקופה';

  @override
  String get periodLast7Days => '7 הימים האחרונים';

  @override
  String get periodLast30Days => '30 הימים האחרונים';

  @override
  String get periodThisMonth => 'החודש';

  @override
  String get periodOwnDates => 'בחירת תאריכים';

  @override
  String get periodFrom => 'מתאריך';

  @override
  String get periodTo => 'עד תאריך';

  @override
  String periodDates(String first, String last) {
    return '$first עד $last';
  }

  @override
  String get periodNoData => 'אין נתונים לתקופה זו';

  @override
  String get periodOpened => 'נפתחו';

  @override
  String get periodFixed => 'תוקנו';

  @override
  String get periodNoRepair => 'נסגרו ללא תיקון';

  @override
  String get periodNoRepairNote => 'לא נספרו כתוקנו';

  @override
  String get periodResponse => 'זמן תגובה ממוצע';

  @override
  String get periodResponseDays => 'זמן תגובה ממוצע (ימים)';

  @override
  String get periodResponseHours => 'זמן תגובה ממוצע (שעות)';

  @override
  String periodLessThan(String value) {
    return 'פחות מ-$value';
  }

  @override
  String get periodNothingFixed => 'לא תוקנו תקלות בתקופה זו';

  @override
  String get periodNotMeasured => 'זמן הסגירה עדיין לא ידוע';

  @override
  String periodMeasured(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'מהפתיחה עד התיקון, לפי $count תקלות',
      one: 'מהפתיחה עד התיקון, לפי תקלה אחת',
    );
    return '$_temp0';
  }
}
