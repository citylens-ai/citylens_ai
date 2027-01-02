import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';
import 'app_localizations_he.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
    Locale('he'),
  ];

  /// No description provided for @appName.
  ///
  /// In he, this message translates to:
  /// **'CityLens AI'**
  String get appName;

  /// Name of this language, written in this language. Shown on the language toggle.
  ///
  /// In he, this message translates to:
  /// **'עברית'**
  String get languageNameNative;

  /// SnackBar shown by buttons that will need a backend later.
  ///
  /// In he, this message translates to:
  /// **'הדגמה בלבד – אין עדיין שרת'**
  String get demoNoBackend;

  /// Screen-reader label of the app logo.
  ///
  /// In he, this message translates to:
  /// **'הלוגו של CityLens AI'**
  String get appLogoLabel;

  /// No description provided for @loginTagline.
  ///
  /// In he, this message translates to:
  /// **'עין חכמה לתחזוקת היישוב'**
  String get loginTagline;

  /// No description provided for @aiSuggestion.
  ///
  /// In he, this message translates to:
  /// **'הצעת AI'**
  String get aiSuggestion;

  /// No description provided for @aiDetection.
  ///
  /// In he, this message translates to:
  /// **'זיהוי AI'**
  String get aiDetection;

  /// No description provided for @emailLabel.
  ///
  /// In he, this message translates to:
  /// **'דוא\"ל:'**
  String get emailLabel;

  /// No description provided for @emailHint.
  ///
  /// In he, this message translates to:
  /// **'name@example.com'**
  String get emailHint;

  /// No description provided for @passwordLabel.
  ///
  /// In he, this message translates to:
  /// **'סיסמה:'**
  String get passwordLabel;

  /// No description provided for @showPassword.
  ///
  /// In he, this message translates to:
  /// **'הצג סיסמה'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In he, this message translates to:
  /// **'הסתר סיסמה'**
  String get hidePassword;

  /// No description provided for @rememberMe.
  ///
  /// In he, this message translates to:
  /// **'זכור אותי'**
  String get rememberMe;

  /// S-1, after an automatic sign-out (FR-65).
  ///
  /// In he, this message translates to:
  /// **'לא השתמשת באפליקציה במשך {days} יום, לכן יש להיכנס שוב.'**
  String signedOutInactive(int days);

  /// No description provided for @forgotPassword.
  ///
  /// In he, this message translates to:
  /// **'שכחתי סיסמה'**
  String get forgotPassword;

  /// No description provided for @createAccount.
  ///
  /// In he, this message translates to:
  /// **'אין לך חשבון? הרשמה'**
  String get createAccount;

  /// No description provided for @emailRequired.
  ///
  /// In he, this message translates to:
  /// **'יש להזין דוא\"ל'**
  String get emailRequired;

  /// No description provided for @emailInvalid.
  ///
  /// In he, this message translates to:
  /// **'כתובת הדוא\"ל אינה תקינה'**
  String get emailInvalid;

  /// No description provided for @passwordRequired.
  ///
  /// In he, this message translates to:
  /// **'יש להזין סיסמה'**
  String get passwordRequired;

  /// No description provided for @passwordTooShort.
  ///
  /// In he, this message translates to:
  /// **'הסיסמה צריכה להכיל לפחות {min} תווים'**
  String passwordTooShort(int min);

  /// No description provided for @passwordHelper.
  ///
  /// In he, this message translates to:
  /// **'לפחות {min} תווים'**
  String passwordHelper(int min);

  /// No description provided for @passwordsDoNotMatch.
  ///
  /// In he, this message translates to:
  /// **'הסיסמאות אינן תואמות'**
  String get passwordsDoNotMatch;

  /// No description provided for @authErrorInvalidCredentials.
  ///
  /// In he, this message translates to:
  /// **'דוא\"ל או סיסמה שגויים'**
  String get authErrorInvalidCredentials;

  /// No description provided for @authErrorEmailInUse.
  ///
  /// In he, this message translates to:
  /// **'כבר קיים חשבון עם הדוא\"ל הזה'**
  String get authErrorEmailInUse;

  /// No description provided for @authErrorWeakPassword.
  ///
  /// In he, this message translates to:
  /// **'הסיסמה חלשה מדי'**
  String get authErrorWeakPassword;

  /// No description provided for @authErrorTooManyRequests.
  ///
  /// In he, this message translates to:
  /// **'יותר מדי ניסיונות. נסו שוב בעוד כמה דקות'**
  String get authErrorTooManyRequests;

  /// No description provided for @authErrorNetwork.
  ///
  /// In he, this message translates to:
  /// **'אין חיבור לאינטרנט. בדקו את החיבור ונסו שוב'**
  String get authErrorNetwork;

  /// No description provided for @authErrorUnknown.
  ///
  /// In he, this message translates to:
  /// **'משהו השתבש. נסו שוב'**
  String get authErrorUnknown;

  /// No description provided for @signUpTitle.
  ///
  /// In he, this message translates to:
  /// **'יצירת חשבון'**
  String get signUpTitle;

  /// No description provided for @signUpIntro.
  ///
  /// In he, this message translates to:
  /// **'חשבון חדש נפתח כתושב. אנשי צוות ומנהלים מקבלים הרשאה מהמועצה.'**
  String get signUpIntro;

  /// No description provided for @confirmPasswordLabel.
  ///
  /// In he, this message translates to:
  /// **'אימות סיסמה:'**
  String get confirmPasswordLabel;

  /// No description provided for @signUpButton.
  ///
  /// In he, this message translates to:
  /// **'יצירת חשבון'**
  String get signUpButton;

  /// No description provided for @haveAccount.
  ///
  /// In he, this message translates to:
  /// **'כבר יש לך חשבון? כניסה'**
  String get haveAccount;

  /// No description provided for @resetPasswordTitle.
  ///
  /// In he, this message translates to:
  /// **'איפוס סיסמה'**
  String get resetPasswordTitle;

  /// No description provided for @resetPasswordBody.
  ///
  /// In he, this message translates to:
  /// **'נשלח קישור לאיפוס הסיסמה לכתובת הדוא\"ל שלך.'**
  String get resetPasswordBody;

  /// No description provided for @sendResetLink.
  ///
  /// In he, this message translates to:
  /// **'שלח קישור'**
  String get sendResetLink;

  /// No description provided for @resetLinkSent.
  ///
  /// In he, this message translates to:
  /// **'אם קיים חשבון עם הדוא\"ל הזה, נשלח אליו קישור לאיפוס'**
  String get resetLinkSent;

  /// No description provided for @login.
  ///
  /// In he, this message translates to:
  /// **'כניסה'**
  String get login;

  /// No description provided for @loginHomeHint.
  ///
  /// In he, this message translates to:
  /// **'מסך הבית נקבע לפי תפקיד החשבון'**
  String get loginHomeHint;

  /// No description provided for @roleResident.
  ///
  /// In he, this message translates to:
  /// **'תושב'**
  String get roleResident;

  /// No description provided for @roleCrew.
  ///
  /// In he, this message translates to:
  /// **'צוות'**
  String get roleCrew;

  /// No description provided for @roleManager.
  ///
  /// In he, this message translates to:
  /// **'מנהל'**
  String get roleManager;

  /// No description provided for @chooseRole.
  ///
  /// In he, this message translates to:
  /// **'מי משתמש באפליקציה?'**
  String get chooseRole;

  /// No description provided for @roleResidentAbout.
  ///
  /// In he, this message translates to:
  /// **'דיווח על מפגעים ומעקב אחר הטיפול'**
  String get roleResidentAbout;

  /// No description provided for @roleCrewAbout.
  ///
  /// In he, this message translates to:
  /// **'מסלול היום, ניווט וסגירת משימות'**
  String get roleCrewAbout;

  /// No description provided for @roleManagerAbout.
  ///
  /// In he, this message translates to:
  /// **'חדר המצב, מדדים ועדיפויות'**
  String get roleManagerAbout;

  /// No description provided for @staffAccountsNote.
  ///
  /// In he, this message translates to:
  /// **'חשבונות לצוות ולמנהלים נפתחים על ידי ההנהלה.'**
  String get staffAccountsNote;

  /// No description provided for @or.
  ///
  /// In he, this message translates to:
  /// **'או'**
  String get or;

  /// No description provided for @continueWithGoogle.
  ///
  /// In he, this message translates to:
  /// **'המשך עם Google'**
  String get continueWithGoogle;

  /// No description provided for @googlePasswordHint.
  ///
  /// In he, this message translates to:
  /// **'יש לך כבר סיסמה? היכנסו איתה, ואז חברו את Google באזור האישי.'**
  String get googlePasswordHint;

  /// No description provided for @googleCancelled.
  ///
  /// In he, this message translates to:
  /// **'הכניסה עם Google לא הושלמה'**
  String get googleCancelled;

  /// No description provided for @googleUnavailable.
  ///
  /// In he, this message translates to:
  /// **'אי אפשר להשתמש ב-Google במכשיר הזה. אפשר להיכנס עם דוא\"ל וסיסמה'**
  String get googleUnavailable;

  /// No description provided for @accountDisabled.
  ///
  /// In he, this message translates to:
  /// **'החשבון הזה מושבת. פנו להנהלה'**
  String get accountDisabled;

  /// No description provided for @accountHasPassword.
  ///
  /// In he, this message translates to:
  /// **'לדוא\"ל הזה יש חשבון עם סיסמה. היכנסו איתה, ואז חברו את Google באזור האישי'**
  String get accountHasPassword;

  /// Once after a sign-in, when the account has another role than the one picked on S-0 (FR-70).
  ///
  /// In he, this message translates to:
  /// **'{role, select, crew{נכנסת לחשבון צוות} manager{נכנסת לחשבון מנהל} other{נכנסת לחשבון תושב}}'**
  String signedInAs(String role);

  /// No description provided for @menuLanguage.
  ///
  /// In he, this message translates to:
  /// **'שפה'**
  String get menuLanguage;

  /// Side menu: title above the choices light, dark, follow the phone (FR-66).
  ///
  /// In he, this message translates to:
  /// **'תצוגה'**
  String get appearanceTitle;

  /// No description provided for @appearanceLight.
  ///
  /// In he, this message translates to:
  /// **'בהיר'**
  String get appearanceLight;

  /// No description provided for @appearanceDark.
  ///
  /// In he, this message translates to:
  /// **'כהה'**
  String get appearanceDark;

  /// No description provided for @appearanceSystem.
  ///
  /// In he, this message translates to:
  /// **'לפי הטלפון'**
  String get appearanceSystem;

  /// No description provided for @switchToLight.
  ///
  /// In he, this message translates to:
  /// **'מעבר למצב בהיר'**
  String get switchToLight;

  /// No description provided for @switchToDark.
  ///
  /// In he, this message translates to:
  /// **'מעבר למצב כהה'**
  String get switchToDark;

  /// No description provided for @logout.
  ///
  /// In he, this message translates to:
  /// **'התנתקות'**
  String get logout;

  /// No description provided for @profileTitle.
  ///
  /// In he, this message translates to:
  /// **'אזור אישי'**
  String get profileTitle;

  /// No description provided for @profileDetailsTitle.
  ///
  /// In he, this message translates to:
  /// **'הפרטים שלי'**
  String get profileDetailsTitle;

  /// No description provided for @roleLabel.
  ///
  /// In he, this message translates to:
  /// **'תפקיד:'**
  String get roleLabel;

  /// No description provided for @nameLabel.
  ///
  /// In he, this message translates to:
  /// **'שם:'**
  String get nameLabel;

  /// No description provided for @nameHelper.
  ///
  /// In he, this message translates to:
  /// **'עד {max} תווים. השם מוצג רק לך'**
  String nameHelper(int max);

  /// No description provided for @nameTooLong.
  ///
  /// In he, this message translates to:
  /// **'השם ארוך מדי: עד {max} תווים'**
  String nameTooLong(int max);

  /// No description provided for @saveName.
  ///
  /// In he, this message translates to:
  /// **'שמור שם'**
  String get saveName;

  /// No description provided for @nameSaved.
  ///
  /// In he, this message translates to:
  /// **'השם נשמר'**
  String get nameSaved;

  /// No description provided for @nameRemoved.
  ///
  /// In he, this message translates to:
  /// **'השם הוסר'**
  String get nameRemoved;

  /// No description provided for @namePending.
  ///
  /// In he, this message translates to:
  /// **'אין תשובה מהשרת. השם יישמר כשיהיה חיבור'**
  String get namePending;

  /// No description provided for @changePasswordTitle.
  ///
  /// In he, this message translates to:
  /// **'החלפת סיסמה'**
  String get changePasswordTitle;

  /// No description provided for @currentPasswordLabel.
  ///
  /// In he, this message translates to:
  /// **'סיסמה נוכחית:'**
  String get currentPasswordLabel;

  /// No description provided for @newPasswordLabel.
  ///
  /// In he, this message translates to:
  /// **'סיסמה חדשה:'**
  String get newPasswordLabel;

  /// No description provided for @repeatNewPasswordLabel.
  ///
  /// In he, this message translates to:
  /// **'חזרה על הסיסמה החדשה:'**
  String get repeatNewPasswordLabel;

  /// No description provided for @changePasswordButton.
  ///
  /// In he, this message translates to:
  /// **'החלף סיסמה'**
  String get changePasswordButton;

  /// No description provided for @passwordChanged.
  ///
  /// In he, this message translates to:
  /// **'הסיסמה הוחלפה'**
  String get passwordChanged;

  /// No description provided for @changePasswordNote.
  ///
  /// In he, this message translates to:
  /// **'במכשירים אחרים תידרש כניסה מחדש עם הסיסמה החדשה.'**
  String get changePasswordNote;

  /// No description provided for @authErrorWrongCurrentPassword.
  ///
  /// In he, this message translates to:
  /// **'הסיסמה הנוכחית שגויה'**
  String get authErrorWrongCurrentPassword;

  /// No description provided for @verifyEmailTitle.
  ///
  /// In he, this message translates to:
  /// **'אימות הדוא\"ל'**
  String get verifyEmailTitle;

  /// No description provided for @verifyEmailBody.
  ///
  /// In he, this message translates to:
  /// **'אימות הכתובת שומר על הסיסמה שלך. האפליקציה עובדת גם בלי האימות.'**
  String get verifyEmailBody;

  /// No description provided for @verifyEmailButton.
  ///
  /// In he, this message translates to:
  /// **'שלח קישור לאימות'**
  String get verifyEmailButton;

  /// No description provided for @verifyEmailWait.
  ///
  /// In he, this message translates to:
  /// **'אפשר לשלוח שוב בעוד {seconds} שניות'**
  String verifyEmailWait(int seconds);

  /// No description provided for @verifyEmailSent.
  ///
  /// In he, this message translates to:
  /// **'נשלח דוא\"ל עם קישור. פתחו את הקישור וחזרו לאפליקציה. לא הגיע? בדקו בדואר הזבל.'**
  String get verifyEmailSent;

  /// No description provided for @emailVerified.
  ///
  /// In he, this message translates to:
  /// **'הדוא\"ל מאומת'**
  String get emailVerified;

  /// No description provided for @connectGoogle.
  ///
  /// In he, this message translates to:
  /// **'חיבור Google'**
  String get connectGoogle;

  /// No description provided for @connectGoogleBody.
  ///
  /// In he, this message translates to:
  /// **'אחרי החיבור אפשר להיכנס גם עם Google. הסיסמה ממשיכה לעבוד.'**
  String get connectGoogleBody;

  /// No description provided for @googleConnected.
  ///
  /// In he, this message translates to:
  /// **'Google מחובר. אפשר להיכנס איתו או עם הסיסמה'**
  String get googleConnected;

  /// No description provided for @googleInUse.
  ///
  /// In he, this message translates to:
  /// **'חשבון Google הזה כבר שייך לחשבון אחר'**
  String get googleInUse;

  /// No description provided for @googleOtherAccount.
  ///
  /// In he, this message translates to:
  /// **'נבחר חשבון Google אחר. בחרו את החשבון שמחובר לכאן'**
  String get googleOtherAccount;

  /// No description provided for @addPasswordTitle.
  ///
  /// In he, this message translates to:
  /// **'הוספת סיסמה'**
  String get addPasswordTitle;

  /// No description provided for @addPasswordBody.
  ///
  /// In he, this message translates to:
  /// **'לחשבון שלך אין סיסמה, והכניסה היא עם Google. אפשר להוסיף סיסמה, ו-Google ימשיך לעבוד. צריך לבחור שוב את חשבון Google.'**
  String get addPasswordBody;

  /// No description provided for @addPasswordButton.
  ///
  /// In he, this message translates to:
  /// **'בחר חשבון Google והוסף'**
  String get addPasswordButton;

  /// No description provided for @passwordAdded.
  ///
  /// In he, this message translates to:
  /// **'הסיסמה נוספה'**
  String get passwordAdded;

  /// No description provided for @typePothole.
  ///
  /// In he, this message translates to:
  /// **'בור בכביש'**
  String get typePothole;

  /// No description provided for @typeBrokenLight.
  ///
  /// In he, this message translates to:
  /// **'פנס שבור'**
  String get typeBrokenLight;

  /// No description provided for @typeWaste.
  ///
  /// In he, this message translates to:
  /// **'פסולת'**
  String get typeWaste;

  /// No description provided for @typeBrokenSidewalk.
  ///
  /// In he, this message translates to:
  /// **'מדרכה שבורה'**
  String get typeBrokenSidewalk;

  /// No description provided for @typeOther.
  ///
  /// In he, this message translates to:
  /// **'אחר'**
  String get typeOther;

  /// No description provided for @statusReceived.
  ///
  /// In he, this message translates to:
  /// **'התקבל'**
  String get statusReceived;

  /// No description provided for @statusPlanned.
  ///
  /// In he, this message translates to:
  /// **'מתוכנן'**
  String get statusPlanned;

  /// No description provided for @statusFixed.
  ///
  /// In he, this message translates to:
  /// **'תוקן'**
  String get statusFixed;

  /// No description provided for @typeLabel.
  ///
  /// In he, this message translates to:
  /// **'סוג'**
  String get typeLabel;

  /// No description provided for @severityLabel.
  ///
  /// In he, this message translates to:
  /// **'חומרה'**
  String get severityLabel;

  /// No description provided for @statusLabel.
  ///
  /// In he, this message translates to:
  /// **'סטטוס'**
  String get statusLabel;

  /// No description provided for @severityValue.
  ///
  /// In he, this message translates to:
  /// **'חומרה {level}'**
  String severityValue(int level);

  /// No description provided for @reportersCount.
  ///
  /// In he, this message translates to:
  /// **'{count, plural, =1{מדווח אחד} other{{count} מדווחים}}'**
  String reportersCount(int count);

  /// No description provided for @map.
  ///
  /// In he, this message translates to:
  /// **'מפה'**
  String get map;

  /// No description provided for @dailyRouteTitle.
  ///
  /// In he, this message translates to:
  /// **'מסלול היום'**
  String get dailyRouteTitle;

  /// No description provided for @routeSummary.
  ///
  /// In he, this message translates to:
  /// **'{tasks} משימות · {km} ק\"מ · {duration} שעות'**
  String routeSummary(int tasks, int km, String duration);

  /// No description provided for @startDrive.
  ///
  /// In he, this message translates to:
  /// **'התחל נסיעה'**
  String get startDrive;

  /// No description provided for @driveModeTitle.
  ///
  /// In he, this message translates to:
  /// **'מצב נסיעה'**
  String get driveModeTitle;

  /// No description provided for @driveActive.
  ///
  /// In he, this message translates to:
  /// **'פעיל'**
  String get driveActive;

  /// No description provided for @captureEvery.
  ///
  /// In he, this message translates to:
  /// **'מצלם כל {meters} מטר'**
  String captureEvery(int meters);

  /// No description provided for @driveCounters.
  ///
  /// In he, this message translates to:
  /// **'צולמו: {captured} · זוהו: {detected}'**
  String driveCounters(int captured, int detected);

  /// No description provided for @captureNow.
  ///
  /// In he, this message translates to:
  /// **'צלם\nעכשיו'**
  String get captureNow;

  /// No description provided for @endDrive.
  ///
  /// In he, this message translates to:
  /// **'סיום נסיעה'**
  String get endDrive;

  /// S-3: confirmation dialog before ending the drive (button, back arrow, back gesture).
  ///
  /// In he, this message translates to:
  /// **'לסיים את הנסיעה?'**
  String get endDriveTitle;

  /// No description provided for @endDriveMessage.
  ///
  /// In he, this message translates to:
  /// **'הצילום האוטומטי ייעצר. אחר כך תעברו על הממצאים, ותאשרו או תדחו כל אחד.'**
  String get endDriveMessage;

  /// No description provided for @detectionsReviewTitle.
  ///
  /// In he, this message translates to:
  /// **'תקלות שזוהו'**
  String get detectionsReviewTitle;

  /// No description provided for @detectionCounter.
  ///
  /// In he, this message translates to:
  /// **'{current} מתוך {total}'**
  String detectionCounter(int current, int total);

  /// No description provided for @approve.
  ///
  /// In he, this message translates to:
  /// **'אישור'**
  String get approve;

  /// No description provided for @reject.
  ///
  /// In he, this message translates to:
  /// **'דחייה'**
  String get reject;

  /// No description provided for @nextDetection.
  ///
  /// In he, this message translates to:
  /// **'הממצא הבא'**
  String get nextDetection;

  /// No description provided for @finishAndReturn.
  ///
  /// In he, this message translates to:
  /// **'סיום וחזרה למסלול'**
  String get finishAndReturn;

  /// No description provided for @taskDetailsTitle.
  ///
  /// In he, this message translates to:
  /// **'פרטי משימה'**
  String get taskDetailsTitle;

  /// No description provided for @issuePhotos.
  ///
  /// In he, this message translates to:
  /// **'תמונות התקלה'**
  String get issuePhotos;

  /// No description provided for @openedDaysAgo.
  ///
  /// In he, this message translates to:
  /// **'{days, plural, =0{נפתח היום} =1{נפתח לפני יום} =2{נפתח לפני יומיים} other{נפתח לפני {days} ימים}}'**
  String openedDaysAgo(int days);

  /// No description provided for @navigateToTask.
  ///
  /// In he, this message translates to:
  /// **'נווט למשימה'**
  String get navigateToTask;

  /// No description provided for @takeAfterPhoto.
  ///
  /// In he, this message translates to:
  /// **'צלם תמונת \"אחרי\"'**
  String get takeAfterPhoto;

  /// No description provided for @closingTitle.
  ///
  /// In he, this message translates to:
  /// **'סגירת המשימה'**
  String get closingTitle;

  /// No description provided for @closeTask.
  ///
  /// In he, this message translates to:
  /// **'סגור משימה'**
  String get closeTask;

  /// No description provided for @taskNotFound.
  ///
  /// In he, this message translates to:
  /// **'המשימה לא נמצאה. ייתכן שהיא נמחקה.'**
  String get taskNotFound;

  /// No description provided for @taskLoadError.
  ///
  /// In he, this message translates to:
  /// **'לא ניתן לטעון את המשימה. בדוק את החיבור ונסה שוב.'**
  String get taskLoadError;

  /// S-5: opening date of the issue
  ///
  /// In he, this message translates to:
  /// **'נפתח ב-{date}'**
  String openedOn(String date);

  /// S-5: title above what residents wrote. count = how many texts are shown.
  ///
  /// In he, this message translates to:
  /// **'{count, plural, =1{מהתושב} other{מהתושבים}}'**
  String fromResidents(int count);

  /// No description provided for @originalPhoto.
  ///
  /// In he, this message translates to:
  /// **'תמונה מקורית'**
  String get originalPhoto;

  /// No description provided for @noOriginalPhoto.
  ///
  /// In he, this message translates to:
  /// **'אין תמונה מקורית לתקלה הזו'**
  String get noOriginalPhoto;

  /// No description provided for @originalPhotoLoadError.
  ///
  /// In he, this message translates to:
  /// **'לא ניתן לטעון את התמונה'**
  String get originalPhotoLoadError;

  /// No description provided for @afterPhoto.
  ///
  /// In he, this message translates to:
  /// **'תמונת \"אחרי\"'**
  String get afterPhoto;

  /// No description provided for @retakeAfterPhoto.
  ///
  /// In he, this message translates to:
  /// **'צלם שוב'**
  String get retakeAfterPhoto;

  /// No description provided for @closeNeedsAfterPhoto.
  ///
  /// In he, this message translates to:
  /// **'כדי לסגור, צלם קודם תמונת \"אחרי\"'**
  String get closeNeedsAfterPhoto;

  /// No description provided for @taskClosedSent.
  ///
  /// In he, this message translates to:
  /// **'המשימה נסגרה'**
  String get taskClosedSent;

  /// No description provided for @taskClosedPending.
  ///
  /// In he, this message translates to:
  /// **'המשימה נסגרה. ממתין לשליחה: היא תישלח כשהחיבור יחזור'**
  String get taskClosedPending;

  /// No description provided for @closeFailed.
  ///
  /// In he, this message translates to:
  /// **'לא ניתן לסגור את המשימה. נסה שוב'**
  String get closeFailed;

  /// No description provided for @taskAlreadyClosed.
  ///
  /// In he, this message translates to:
  /// **'המשימה נסגרה'**
  String get taskAlreadyClosed;

  /// S-5: closing date of the issue
  ///
  /// In he, this message translates to:
  /// **'נסגרה ב-{date}'**
  String closedOn(String date);

  /// No description provided for @afterPhotoCameraTitle.
  ///
  /// In he, this message translates to:
  /// **'צילום תמונת \"אחרי\"'**
  String get afterPhotoCameraTitle;

  /// No description provided for @capturePhoto.
  ///
  /// In he, this message translates to:
  /// **'צלם'**
  String get capturePhoto;

  /// No description provided for @hideGhostPhoto.
  ///
  /// In he, this message translates to:
  /// **'הסתר תמונה'**
  String get hideGhostPhoto;

  /// No description provided for @showGhostPhoto.
  ///
  /// In he, this message translates to:
  /// **'הצג תמונה'**
  String get showGhostPhoto;

  /// No description provided for @noGhostPhoto.
  ///
  /// In he, this message translates to:
  /// **'אין תמונה מקורית להשוואה'**
  String get noGhostPhoto;

  /// No description provided for @cameraPermissionDenied.
  ///
  /// In he, this message translates to:
  /// **'אין הרשאה למצלמה. אפשר לתת אותה בהגדרות הטלפון.'**
  String get cameraPermissionDenied;

  /// No description provided for @cameraFailed.
  ///
  /// In he, this message translates to:
  /// **'לא ניתן לפתוח את המצלמה'**
  String get cameraFailed;

  /// No description provided for @tryAgain.
  ///
  /// In he, this message translates to:
  /// **'נסה שוב'**
  String get tryAgain;

  /// No description provided for @photoProcessingFailed.
  ///
  /// In he, this message translates to:
  /// **'לא ניתן היה לעבד את התמונה. צלם שוב'**
  String get photoProcessingFailed;

  /// No description provided for @taskClosed.
  ///
  /// In he, this message translates to:
  /// **'המשימה נסגרה (הדגמה)'**
  String get taskClosed;

  /// No description provided for @cantHandleNow.
  ///
  /// In he, this message translates to:
  /// **'לא ניתן לטפל כעת'**
  String get cantHandleNow;

  /// No description provided for @newReportTitle.
  ///
  /// In he, this message translates to:
  /// **'דיווח חדש'**
  String get newReportTitle;

  /// No description provided for @cameraPreview.
  ///
  /// In he, this message translates to:
  /// **'תצוגת מצלמה\nואחר כך התמונה שצולמה'**
  String get cameraPreview;

  /// No description provided for @descriptionLabel.
  ///
  /// In he, this message translates to:
  /// **'תיאור'**
  String get descriptionLabel;

  /// No description provided for @editDescription.
  ///
  /// In he, this message translates to:
  /// **'ערוך תיאור'**
  String get editDescription;

  /// No description provided for @locationDetected.
  ///
  /// In he, this message translates to:
  /// **'המיקום זוהה'**
  String get locationDetected;

  /// No description provided for @changeLocation.
  ///
  /// In he, this message translates to:
  /// **'שינוי'**
  String get changeLocation;

  /// No description provided for @pickLocationTitle.
  ///
  /// In he, this message translates to:
  /// **'בחירת מיקום'**
  String get pickLocationTitle;

  /// No description provided for @pickLocationHint.
  ///
  /// In he, this message translates to:
  /// **'הזיזו את המפה כך שהסיכה תהיה בדיוק על התקלה'**
  String get pickLocationHint;

  /// No description provided for @confirmLocation.
  ///
  /// In he, this message translates to:
  /// **'אישור המיקום'**
  String get confirmLocation;

  /// No description provided for @pickLocationMapLabel.
  ///
  /// In he, this message translates to:
  /// **'מפה לבחירת מיקום. הסיכה באמצע מסמנת את מיקום התקלה.'**
  String get pickLocationMapLabel;

  /// No description provided for @zoomIn.
  ///
  /// In he, this message translates to:
  /// **'הגדלת המפה'**
  String get zoomIn;

  /// No description provided for @zoomOut.
  ///
  /// In he, this message translates to:
  /// **'הקטנת המפה'**
  String get zoomOut;

  /// No description provided for @reportDetailsTitle.
  ///
  /// In he, this message translates to:
  /// **'פרטי התקלה'**
  String get reportDetailsTitle;

  /// No description provided for @sendReport.
  ///
  /// In he, this message translates to:
  /// **'שלח דיווח'**
  String get sendReport;

  /// No description provided for @reportSent.
  ///
  /// In he, this message translates to:
  /// **'הדיווח נשלח (הדגמה)'**
  String get reportSent;

  /// No description provided for @myReportsTitle.
  ///
  /// In he, this message translates to:
  /// **'הדיווחים שלי'**
  String get myReportsTitle;

  /// No description provided for @reportActionsTooltip.
  ///
  /// In he, this message translates to:
  /// **'פעולות על הדיווח'**
  String get reportActionsTooltip;

  /// No description provided for @editAction.
  ///
  /// In he, this message translates to:
  /// **'עריכה'**
  String get editAction;

  /// No description provided for @deleteAction.
  ///
  /// In he, this message translates to:
  /// **'מחיקה'**
  String get deleteAction;

  /// No description provided for @deleteReportTitle.
  ///
  /// In he, this message translates to:
  /// **'למחוק את הדיווח?'**
  String get deleteReportTitle;

  /// No description provided for @deleteReportMessage.
  ///
  /// In he, this message translates to:
  /// **'הדיווח יוסר מהרשימה שלך.'**
  String get deleteReportMessage;

  /// Generic cancel button (dialogs).
  ///
  /// In he, this message translates to:
  /// **'ביטול'**
  String get cancel;

  /// SnackBar action that restores a deleted item.
  ///
  /// In he, this message translates to:
  /// **'שחזר'**
  String get undo;

  /// No description provided for @reportDeleted.
  ///
  /// In he, this message translates to:
  /// **'הדיווח נמחק'**
  String get reportDeleted;

  /// No description provided for @changesSaved.
  ///
  /// In he, this message translates to:
  /// **'השינויים נשמרו'**
  String get changesSaved;

  /// S-7: why a planned/fixed report cannot be edited or deleted.
  ///
  /// In he, this message translates to:
  /// **'אי אפשר לשנות: הצוות כבר מטפל בדיווח'**
  String get reportLockedTooltip;

  /// No description provided for @editReportTitle.
  ///
  /// In he, this message translates to:
  /// **'עריכת דיווח'**
  String get editReportTitle;

  /// No description provided for @saveChanges.
  ///
  /// In he, this message translates to:
  /// **'שמור שינויים'**
  String get saveChanges;

  /// Edit mode of S-6: photo and location are read-only.
  ///
  /// In he, this message translates to:
  /// **'את התמונה והמיקום אי אפשר לשנות. אם הם שגויים, שלחו דיווח חדש.'**
  String get fixedFieldsHint;

  /// No description provided for @dashboardTitle.
  ///
  /// In he, this message translates to:
  /// **'חדר מצב'**
  String get dashboardTitle;

  /// No description provided for @metricOpen.
  ///
  /// In he, this message translates to:
  /// **'פתוחות'**
  String get metricOpen;

  /// No description provided for @tabLiveMap.
  ///
  /// In he, this message translates to:
  /// **'מפה חיה'**
  String get tabLiveMap;

  /// No description provided for @tabStatus.
  ///
  /// In he, this message translates to:
  /// **'סטטוס ומשימות'**
  String get tabStatus;

  /// No description provided for @tabMetrics.
  ///
  /// In he, this message translates to:
  /// **'מדדים'**
  String get tabMetrics;

  /// No description provided for @issuesLoadError.
  ///
  /// In he, this message translates to:
  /// **'לא ניתן לטעון את התקלות. בדוק את החיבור.'**
  String get issuesLoadError;

  /// S-8 filter chip: the filter name and its current value
  ///
  /// In he, this message translates to:
  /// **'{label}: {value}'**
  String filterChipLabel(String label, String value);

  /// No description provided for @filterAll.
  ///
  /// In he, this message translates to:
  /// **'הכול'**
  String get filterAll;

  /// No description provided for @severityAtLeast.
  ///
  /// In he, this message translates to:
  /// **'{level} ומעלה'**
  String severityAtLeast(int level);

  /// No description provided for @statusOpen.
  ///
  /// In he, this message translates to:
  /// **'פתוחות'**
  String get statusOpen;

  /// No description provided for @noIssuesYet.
  ///
  /// In he, this message translates to:
  /// **'אין עדיין תקלות'**
  String get noIssuesYet;

  /// No description provided for @noMatchingIssues.
  ///
  /// In he, this message translates to:
  /// **'אין תקלות מתאימות'**
  String get noMatchingIssues;

  /// No description provided for @clearFilter.
  ///
  /// In he, this message translates to:
  /// **'נקה סינון'**
  String get clearFilter;

  /// No description provided for @issuesShown.
  ///
  /// In he, this message translates to:
  /// **'{count, plural, =1{תקלה אחת} other{{count} תקלות}}'**
  String issuesShown(int count);

  /// No description provided for @urgentBadge.
  ///
  /// In he, this message translates to:
  /// **'דחופה'**
  String get urgentBadge;

  /// No description provided for @markUrgentAction.
  ///
  /// In he, this message translates to:
  /// **'סמן כדחופה'**
  String get markUrgentAction;

  /// No description provided for @cancelUrgentAction.
  ///
  /// In he, this message translates to:
  /// **'בטל דחופה'**
  String get cancelUrgentAction;

  /// No description provided for @markedUrgent.
  ///
  /// In he, this message translates to:
  /// **'התקלה סומנה כדחופה'**
  String get markedUrgent;

  /// No description provided for @urgentCancelled.
  ///
  /// In he, this message translates to:
  /// **'סימון הדחופה בוטל'**
  String get urgentCancelled;

  /// No description provided for @urgentFailed.
  ///
  /// In he, this message translates to:
  /// **'לא ניתן לעדכן. נסה שוב'**
  String get urgentFailed;

  /// No description provided for @sectionPlanned.
  ///
  /// In he, this message translates to:
  /// **'מתוכננות'**
  String get sectionPlanned;

  /// S-8: "planned" means approved for work, never a date.
  ///
  /// In he, this message translates to:
  /// **'המנהל אישר אותן לטיפול. זה לא תאריך: את סדר העבודה קובע מסלול היום.'**
  String get sectionPlannedHint;

  /// No description provided for @sectionReceived.
  ///
  /// In he, this message translates to:
  /// **'התקבלו וטרם תוכננו'**
  String get sectionReceived;

  /// No description provided for @sectionReceivedHint.
  ///
  /// In he, this message translates to:
  /// **'גם תקלות שטרם תוכננו יכולות להופיע במסלול היום.'**
  String get sectionReceivedHint;

  /// No description provided for @noPlanned.
  ///
  /// In he, this message translates to:
  /// **'אין תקלות מתוכננות'**
  String get noPlanned;

  /// No description provided for @noRecentlyFixed.
  ///
  /// In he, this message translates to:
  /// **'לא תוקנו תקלות ב-7 הימים האחרונים'**
  String get noRecentlyFixed;

  /// No description provided for @noReceived.
  ///
  /// In he, this message translates to:
  /// **'אין תקלות שממתינות לתכנון'**
  String get noReceived;

  /// No description provided for @markPlannedAction.
  ///
  /// In he, this message translates to:
  /// **'סמן כמתוכננת'**
  String get markPlannedAction;

  /// No description provided for @unplanAction.
  ///
  /// In he, this message translates to:
  /// **'החזר ל\"התקבל\"'**
  String get unplanAction;

  /// No description provided for @markedPlanned.
  ///
  /// In he, this message translates to:
  /// **'התקלה סומנה כמתוכננת'**
  String get markedPlanned;

  /// No description provided for @unplanned.
  ///
  /// In he, this message translates to:
  /// **'התקלה חזרה לסטטוס \"התקבל\"'**
  String get unplanned;

  /// No description provided for @updateWaiting.
  ///
  /// In he, this message translates to:
  /// **'השינוי נשמר בטלפון, ויישלח כשהחיבור יחזור'**
  String get updateWaiting;

  /// No description provided for @issueClosedMeanwhile.
  ///
  /// In he, this message translates to:
  /// **'התקלה כבר נסגרה, ולכן השינוי לא נשמר'**
  String get issueClosedMeanwhile;

  /// No description provided for @trendTitle.
  ///
  /// In he, this message translates to:
  /// **'נפתחו ותוקנו ב-7 הימים האחרונים'**
  String get trendTitle;

  /// No description provided for @trendOpened.
  ///
  /// In he, this message translates to:
  /// **'נפתחו: {count}'**
  String trendOpened(int count);

  /// No description provided for @trendFixed.
  ///
  /// In he, this message translates to:
  /// **'תוקנו: {count}'**
  String trendFixed(int count);

  /// S-8 chart, for screen readers: one day
  ///
  /// In he, this message translates to:
  /// **'{day}: נפתחו {opened}, תוקנו {fixed}'**
  String trendDay(String day, int opened, int fixed);

  /// No description provided for @metricUrgent.
  ///
  /// In he, this message translates to:
  /// **'דחופות'**
  String get metricUrgent;

  /// No description provided for @metricFixed7Days.
  ///
  /// In he, this message translates to:
  /// **'תוקנו ב-7 הימים האחרונים'**
  String get metricFixed7Days;

  /// No description provided for @metricAvgWaiting.
  ///
  /// In he, this message translates to:
  /// **'ימי המתנה בממוצע'**
  String get metricAvgWaiting;

  /// No description provided for @openByTypeTitle.
  ///
  /// In he, this message translates to:
  /// **'תקלות פתוחות לפי סוג'**
  String get openByTypeTitle;

  /// No description provided for @takePhoto.
  ///
  /// In he, this message translates to:
  /// **'צלם תמונה'**
  String get takePhoto;

  /// No description provided for @takePhotoHint.
  ///
  /// In he, this message translates to:
  /// **'צלמו את התקלה. פנים ולוחיות רישוי מטושטשות במכשיר לפני השמירה והשליחה.'**
  String get takePhotoHint;

  /// No description provided for @retakePhoto.
  ///
  /// In he, this message translates to:
  /// **'צלם שוב'**
  String get retakePhoto;

  /// No description provided for @processingPhoto.
  ///
  /// In he, this message translates to:
  /// **'מטשטש ודוחס את התמונה…'**
  String get processingPhoto;

  /// No description provided for @classifyingPhoto.
  ///
  /// In he, this message translates to:
  /// **'ה-AI מזהה את התקלה…'**
  String get classifyingPhoto;

  /// No description provided for @aiUnsure.
  ///
  /// In he, this message translates to:
  /// **'ה-AI לא בטוח (?). בדקו את הסוג.'**
  String get aiUnsure;

  /// No description provided for @aiManual.
  ///
  /// In he, this message translates to:
  /// **'ה-AI לא זיהה בביטחון. בחרו סוג.'**
  String get aiManual;

  /// No description provided for @aiNoIssue.
  ///
  /// In he, this message translates to:
  /// **'לא זוהתה תקלה בתמונה. צלמו שוב או בחרו סוג.'**
  String get aiNoIssue;

  /// No description provided for @aiUnavailable.
  ///
  /// In he, this message translates to:
  /// **'הסיווג האוטומטי אינו זמין כרגע. בחרו סוג, והדיווח יישלח כ\"ממתין לסיווג\".'**
  String get aiUnavailable;

  /// No description provided for @severityOptional.
  ///
  /// In he, this message translates to:
  /// **'חומרה (לא חובה)'**
  String get severityOptional;

  /// No description provided for @severityLowest.
  ///
  /// In he, this message translates to:
  /// **'1 = פגם קל'**
  String get severityLowest;

  /// No description provided for @severityHighest.
  ///
  /// In he, this message translates to:
  /// **'5 = סכנה מיידית'**
  String get severityHighest;

  /// No description provided for @chooseType.
  ///
  /// In he, this message translates to:
  /// **'בחרו סוג תקלה'**
  String get chooseType;

  /// No description provided for @locating.
  ///
  /// In he, this message translates to:
  /// **'מאתר מיקום…'**
  String get locating;

  /// No description provided for @locationFromMap.
  ///
  /// In he, this message translates to:
  /// **'המיקום נבחר על המפה'**
  String get locationFromMap;

  /// No description provided for @locationLowAccuracy.
  ///
  /// In he, this message translates to:
  /// **'המיקום לא מדויק (±{meters} מ\'). כדאי לבדוק על המפה.'**
  String locationLowAccuracy(int meters);

  /// No description provided for @locationOff.
  ///
  /// In he, this message translates to:
  /// **'שירותי המיקום כבויים. הפעילו אותם או סמנו את המיקום על המפה.'**
  String get locationOff;

  /// No description provided for @locationDenied.
  ///
  /// In he, this message translates to:
  /// **'אין הרשאת מיקום. סמנו את המיקום על המפה.'**
  String get locationDenied;

  /// No description provided for @locationDeniedForever.
  ///
  /// In he, this message translates to:
  /// **'הרשאת המיקום חסומה. אפשר לאשר אותה בהגדרות, או לסמן את המיקום על המפה.'**
  String get locationDeniedForever;

  /// No description provided for @locationUnavailable.
  ///
  /// In he, this message translates to:
  /// **'לא התקבל מיקום. נסו שוב או סמנו את המיקום על המפה.'**
  String get locationUnavailable;

  /// No description provided for @chooseOnMap.
  ///
  /// In he, this message translates to:
  /// **'בחירה על המפה'**
  String get chooseOnMap;

  /// No description provided for @openSettings.
  ///
  /// In he, this message translates to:
  /// **'פתח הגדרות'**
  String get openSettings;

  /// No description provided for @sending.
  ///
  /// In he, this message translates to:
  /// **'שולח…'**
  String get sending;

  /// No description provided for @reportSentTitle.
  ///
  /// In he, this message translates to:
  /// **'הדיווח נשלח. תודה!'**
  String get reportSentTitle;

  /// No description provided for @reportSavedOffline.
  ///
  /// In he, this message translates to:
  /// **'הדיווח נשמר במכשיר, ויישלח כשהחיבור יחזור.'**
  String get reportSavedOffline;

  /// No description provided for @reportJoinedTitle.
  ///
  /// In he, this message translates to:
  /// **'התקלה כבר מטופלת'**
  String get reportJoinedTitle;

  /// No description provided for @reportJoinedText.
  ///
  /// In he, this message translates to:
  /// **'צירפנו את הדיווח שלך לתקלה קיימת. סטטוס: {status}. {count, plural, =1{דיווח עליה תושב אחד.} =2{דיווחו עליה שני תושבים.} other{דיווחו עליה {count} תושבים.}}'**
  String reportJoinedText(String status, int count);

  /// No description provided for @reportRepeatedTitle.
  ///
  /// In he, this message translates to:
  /// **'כבר דיווחת על התקלה הזו'**
  String get reportRepeatedTitle;

  /// No description provided for @reportRepeatedText.
  ///
  /// In he, this message translates to:
  /// **'שמרנו גם את הדיווח החדש. סטטוס: {status}. {count, plural, =1{דיווח עליה תושב אחד.} =2{דיווחו עליה שני תושבים.} other{דיווחו עליה {count} תושבים.}}'**
  String reportRepeatedText(String status, int count);

  /// No description provided for @sendFailed.
  ///
  /// In he, this message translates to:
  /// **'השליחה נכשלה. נסו שוב.'**
  String get sendFailed;

  /// No description provided for @photoOfReport.
  ///
  /// In he, this message translates to:
  /// **'תמונת הדיווח (מטושטשת)'**
  String get photoOfReport;

  /// No description provided for @noReportsYet.
  ///
  /// In he, this message translates to:
  /// **'עדיין אין לך דיווחים.'**
  String get noReportsYet;

  /// No description provided for @reportsLoadError.
  ///
  /// In he, this message translates to:
  /// **'לא ניתן לטעון את הדיווחים. בדקו את החיבור ונסו שוב.'**
  String get reportsLoadError;

  /// No description provided for @waitingToSend.
  ///
  /// In he, this message translates to:
  /// **'ממתין לשליחה'**
  String get waitingToSend;

  /// S-2 route summary. km is already formatted, for example 2.4.
  ///
  /// In he, this message translates to:
  /// **'{tasks} משימות · {km} ק\"מ · {duration} שעות'**
  String routeTotals(int tasks, String km, String duration);

  /// No description provided for @refreshRoute.
  ///
  /// In he, this message translates to:
  /// **'רענון המסלול'**
  String get refreshRoute;

  /// No description provided for @routeFromDepot.
  ///
  /// In he, this message translates to:
  /// **'אין מיקום נוכחי בכפר, ולכן המסלול מחושב ממחסן המועצה.'**
  String get routeFromDepot;

  /// No description provided for @noOpenTasks.
  ///
  /// In he, this message translates to:
  /// **'אין משימות פתוחות'**
  String get noOpenTasks;

  /// No description provided for @mapLoadFailed.
  ///
  /// In he, this message translates to:
  /// **'המפה לא נטענה. הרשימה למטה מעודכנת.'**
  String get mapLoadFailed;

  /// No description provided for @routeStartLabel.
  ///
  /// In he, this message translates to:
  /// **'נקודת המוצא'**
  String get routeStartLabel;

  /// No description provided for @navigationUnavailable.
  ///
  /// In he, this message translates to:
  /// **'לא נמצא יישום ניווט. הקואורדינטות: {coordinates}'**
  String navigationUnavailable(String coordinates);

  /// No description provided for @copyCoordinates.
  ///
  /// In he, this message translates to:
  /// **'העתק'**
  String get copyCoordinates;

  /// FR-41 explanation line: the total score, before the parts.
  ///
  /// In he, this message translates to:
  /// **'עדיפות {score}:'**
  String priorityTotal(int score);

  /// FR-41: the points one part adds, after the part.
  ///
  /// In he, this message translates to:
  /// **'({points})'**
  String priorityPoints(int points);

  /// No description provided for @prioritySeverity.
  ///
  /// In he, this message translates to:
  /// **'חומרה {severity}'**
  String prioritySeverity(int severity);

  /// No description provided for @priorityWaiting.
  ///
  /// In he, this message translates to:
  /// **'ממתינה {days, plural, =1{יום אחד} other{{days} ימים}}'**
  String priorityWaiting(int days);

  /// No description provided for @priorityNearSchool.
  ///
  /// In he, this message translates to:
  /// **'{meters} מ\' מבית ספר'**
  String priorityNearSchool(int meters);

  /// No description provided for @priorityNearKindergarten.
  ///
  /// In he, this message translates to:
  /// **'{meters} מ\' מגן ילדים'**
  String priorityNearKindergarten(int meters);

  /// No description provided for @priorityNearClinic.
  ///
  /// In he, this message translates to:
  /// **'{meters} מ\' ממרפאה או בית חולים'**
  String priorityNearClinic(int meters);

  /// No description provided for @priorityNearWorship.
  ///
  /// In he, this message translates to:
  /// **'{meters} מ\' ממקום תפילה'**
  String priorityNearWorship(int meters);

  /// No description provided for @priorityRain.
  ///
  /// In he, this message translates to:
  /// **'גשם מחר'**
  String get priorityRain;

  /// No description provided for @weatherDataCredit.
  ///
  /// In he, this message translates to:
  /// **'נתוני מזג אוויר: Open-Meteo.com'**
  String get weatherDataCredit;

  /// No description provided for @detailsAfterPhoto.
  ///
  /// In he, this message translates to:
  /// **'יתמלאו אחרי הצילום.'**
  String get detailsAfterPhoto;

  /// No description provided for @locationTitle.
  ///
  /// In he, this message translates to:
  /// **'מיקום'**
  String get locationTitle;

  /// No description provided for @locationAfterPhoto.
  ///
  /// In he, this message translates to:
  /// **'יתמלא אחרי הצילום.'**
  String get locationAfterPhoto;

  /// No description provided for @photoBlurBadge.
  ///
  /// In he, this message translates to:
  /// **'טשטוש פנים ולוחיות במכשיר'**
  String get photoBlurBadge;

  /// No description provided for @dateToday.
  ///
  /// In he, this message translates to:
  /// **'היום, {time}'**
  String dateToday(String time);

  /// No description provided for @dateYesterday.
  ///
  /// In he, this message translates to:
  /// **'אתמול, {time}'**
  String dateYesterday(String time);

  /// No description provided for @dateAndTime.
  ///
  /// In he, this message translates to:
  /// **'{date}, {time}'**
  String dateAndTime(String date, String time);

  /// No description provided for @descriptionRequired.
  ///
  /// In he, this message translates to:
  /// **'לסוג \"אחר\" צריך לכתוב תיאור קצר של התקלה.'**
  String get descriptionRequired;

  /// No description provided for @chooseFromGallery.
  ///
  /// In he, this message translates to:
  /// **'בחירה מהגלריה'**
  String get chooseFromGallery;

  /// No description provided for @addPhotoTitle.
  ///
  /// In he, this message translates to:
  /// **'עוד תמונות (לא חובה)'**
  String get addPhotoTitle;

  /// No description provided for @photosCount.
  ///
  /// In he, this message translates to:
  /// **'{count} מתוך {max} תמונות'**
  String photosCount(int count, int max);

  /// No description provided for @mainPhotoHint.
  ///
  /// In he, this message translates to:
  /// **'ה-AI בודק רק את התמונה הראשית.'**
  String get mainPhotoHint;

  /// No description provided for @takeAnotherPhoto.
  ///
  /// In he, this message translates to:
  /// **'צילום'**
  String get takeAnotherPhoto;

  /// No description provided for @galleryButton.
  ///
  /// In he, this message translates to:
  /// **'גלריה'**
  String get galleryButton;

  /// No description provided for @takeAnotherPhotoLabel.
  ///
  /// In he, this message translates to:
  /// **'צילום תמונה נוספת'**
  String get takeAnotherPhotoLabel;

  /// No description provided for @galleryButtonLabel.
  ///
  /// In he, this message translates to:
  /// **'הוספת תמונה מהגלריה'**
  String get galleryButtonLabel;

  /// No description provided for @extraPhoto.
  ///
  /// In he, this message translates to:
  /// **'תמונה {number}'**
  String extraPhoto(int number);

  /// No description provided for @makeMainPhoto.
  ///
  /// In he, this message translates to:
  /// **'הפיכה לראשית'**
  String get makeMainPhoto;

  /// No description provided for @removePhoto.
  ///
  /// In he, this message translates to:
  /// **'הסרת התמונה'**
  String get removePhoto;

  /// No description provided for @galleryFailed.
  ///
  /// In he, this message translates to:
  /// **'לא ניתן לפתוח את הגלריה. נסו שוב.'**
  String get galleryFailed;

  /// No description provided for @oldPhotoTitle.
  ///
  /// In he, this message translates to:
  /// **'הבעיה עדיין שם?'**
  String get oldPhotoTitle;

  /// No description provided for @oldPhotoDate.
  ///
  /// In he, this message translates to:
  /// **'התמונה צולמה ב-{date}.'**
  String oldPhotoDate(String date);

  /// No description provided for @oldPhotoNoDate.
  ///
  /// In he, this message translates to:
  /// **'לא ידוע מתי צולמה התמונה.'**
  String get oldPhotoNoDate;

  /// No description provided for @oldPhotoYes.
  ///
  /// In he, this message translates to:
  /// **'כן, עדיין שם'**
  String get oldPhotoYes;

  /// No description provided for @oldPhotoNo.
  ///
  /// In he, this message translates to:
  /// **'לא'**
  String get oldPhotoNo;

  /// No description provided for @sendAnywayTitle.
  ///
  /// In he, this message translates to:
  /// **'ה-AI לא זיהה תקלה בתמונה. לשלוח בכל זאת?'**
  String get sendAnywayTitle;

  /// No description provided for @sendAnywayText.
  ///
  /// In he, this message translates to:
  /// **'אם יש תקלה, אפשר לשלוח. הצוות יבדוק.'**
  String get sendAnywayText;

  /// No description provided for @sendAnyway.
  ///
  /// In he, this message translates to:
  /// **'שליחה בכל זאת'**
  String get sendAnyway;

  /// No description provided for @backToReport.
  ///
  /// In he, this message translates to:
  /// **'חזרה לדיווח'**
  String get backToReport;

  /// No description provided for @locationFromPhoto.
  ///
  /// In he, this message translates to:
  /// **'המיקום נלקח מהתמונה'**
  String get locationFromPhoto;

  /// No description provided for @confirmPlaceNotice.
  ///
  /// In he, this message translates to:
  /// **'בחרתם תמונה מהגלריה. לפני השליחה, אשרו במפה איפה התקלה.'**
  String get confirmPlaceNotice;

  /// No description provided for @confirmPlaceButton.
  ///
  /// In he, this message translates to:
  /// **'אישור המקום במפה'**
  String get confirmPlaceButton;

  /// No description provided for @photoOf.
  ///
  /// In he, this message translates to:
  /// **'תמונה {index} מתוך {total}'**
  String photoOf(int index, int total);

  /// No description provided for @previousPhoto.
  ///
  /// In he, this message translates to:
  /// **'התמונה הקודמת'**
  String get previousPhoto;

  /// No description provided for @nextPhoto.
  ///
  /// In he, this message translates to:
  /// **'התמונה הבאה'**
  String get nextPhoto;

  /// No description provided for @staffTitle.
  ///
  /// In he, this message translates to:
  /// **'עובדים'**
  String get staffTitle;

  /// No description provided for @staffEmpty.
  ///
  /// In he, this message translates to:
  /// **'עוד אין עובדים. אפשר להוסיף את הראשון.'**
  String get staffEmpty;

  /// No description provided for @staffLoadError.
  ///
  /// In he, this message translates to:
  /// **'לא הצלחנו לטעון את רשימת העובדים.'**
  String get staffLoadError;

  /// No description provided for @staffAdd.
  ///
  /// In he, this message translates to:
  /// **'הוספת עובד'**
  String get staffAdd;

  /// No description provided for @staffActive.
  ///
  /// In he, this message translates to:
  /// **'פעיל'**
  String get staffActive;

  /// No description provided for @staffRemoved.
  ///
  /// In he, this message translates to:
  /// **'הוסר'**
  String get staffRemoved;

  /// No description provided for @staffRemove.
  ///
  /// In he, this message translates to:
  /// **'הסרת העובד'**
  String get staffRemove;

  /// No description provided for @staffRestore.
  ///
  /// In he, this message translates to:
  /// **'החזרת העובד'**
  String get staffRestore;

  /// No description provided for @staffWaiting.
  ///
  /// In he, this message translates to:
  /// **'ממתין לאישור מהשרת…'**
  String get staffWaiting;

  /// No description provided for @staffRemoveTitle.
  ///
  /// In he, this message translates to:
  /// **'להסיר את {name}?'**
  String staffRemoveTitle(String name);

  /// No description provided for @staffRemoveText.
  ///
  /// In he, this message translates to:
  /// **'הגישה תיחסם מיד, גם אחרי איפוס סיסמה. מה שכבר נעשה נשמר, ואפשר להחזיר את הגישה בכל עת.'**
  String get staffRemoveText;

  /// No description provided for @staffRemovedDone.
  ///
  /// In he, this message translates to:
  /// **'הגישה של {name} נחסמה.'**
  String staffRemovedDone(String name);

  /// No description provided for @staffRestoredDone.
  ///
  /// In he, this message translates to:
  /// **'הגישה של {name} הוחזרה.'**
  String staffRestoredDone(String name);

  /// No description provided for @staffCodeLabel.
  ///
  /// In he, this message translates to:
  /// **'קוד עובד:'**
  String get staffCodeLabel;

  /// No description provided for @staffAddedOn.
  ///
  /// In he, this message translates to:
  /// **'נוסף ב-{date}'**
  String staffAddedOn(String date);

  /// No description provided for @staffNameLabel.
  ///
  /// In he, this message translates to:
  /// **'שם מלא:'**
  String get staffNameLabel;

  /// No description provided for @staffNameRequired.
  ///
  /// In he, this message translates to:
  /// **'יש להזין שם מלא'**
  String get staffNameRequired;

  /// No description provided for @staffEmailOptional.
  ///
  /// In he, this message translates to:
  /// **'דוא\"ל (לא חובה):'**
  String get staffEmailOptional;

  /// No description provided for @staffEmailRepeat.
  ///
  /// In he, this message translates to:
  /// **'הדוא\"ל שוב:'**
  String get staffEmailRepeat;

  /// No description provided for @staffEmailsDiffer.
  ///
  /// In he, this message translates to:
  /// **'שתי הכתובות אינן זהות'**
  String get staffEmailsDiffer;

  /// No description provided for @staffNoEmailNote.
  ///
  /// In he, this message translates to:
  /// **'בלי דוא\"ל אי אפשר לשחזר סיסמה שנשכחה, עד שהעובד יוסיף כתובת באזור האישי.'**
  String get staffNoEmailNote;

  /// No description provided for @staffNeedsConnection.
  ///
  /// In he, this message translates to:
  /// **'להוספת עובד צריך חיבור לאינטרנט.'**
  String get staffNeedsConnection;

  /// No description provided for @staffCreate.
  ///
  /// In he, this message translates to:
  /// **'יצירת החשבון'**
  String get staffCreate;

  /// No description provided for @staffTryAgain.
  ///
  /// In he, this message translates to:
  /// **'ניסיון נוסף'**
  String get staffTryAgain;

  /// No description provided for @staffCreatedTitle.
  ///
  /// In he, this message translates to:
  /// **'החשבון של {name} מוכן'**
  String staffCreatedTitle(String name);

  /// No description provided for @staffPasswordOnce.
  ///
  /// In he, this message translates to:
  /// **'הסיסמה מוצגת רק עכשיו, ואי אפשר להציג אותה שוב. מסרו אותה לעובד לפני שסוגרים את המסך.'**
  String get staffPasswordOnce;

  /// No description provided for @staffFirstPasswordLabel.
  ///
  /// In he, this message translates to:
  /// **'סיסמה ראשונה:'**
  String get staffFirstPasswordLabel;

  /// No description provided for @copy.
  ///
  /// In he, this message translates to:
  /// **'העתקה'**
  String get copy;

  /// No description provided for @share.
  ///
  /// In he, this message translates to:
  /// **'שיתוף'**
  String get share;

  /// No description provided for @copied.
  ///
  /// In he, this message translates to:
  /// **'הועתק'**
  String get copied;

  /// No description provided for @staffShareText.
  ///
  /// In he, this message translates to:
  /// **'כניסה ל-CityLens AI\nקוד עובד: {code}\nסיסמה ראשונה: {password}\nבאפליקציה בוחרים \"{role}\", ונכנסים עם הקוד והסיסמה.'**
  String staffShareText(String code, String password, String role);

  /// No description provided for @done.
  ///
  /// In he, this message translates to:
  /// **'סיום'**
  String get done;

  /// No description provided for @staffCloseTitle.
  ///
  /// In he, this message translates to:
  /// **'הסיסמה נמסרה לעובד?'**
  String get staffCloseTitle;

  /// No description provided for @staffCloseText.
  ///
  /// In he, this message translates to:
  /// **'אחרי סגירת המסך אי אפשר לראות אותה שוב.'**
  String get staffCloseText;

  /// No description provided for @staffCloseYes.
  ///
  /// In he, this message translates to:
  /// **'כן, לסגור'**
  String get staffCloseYes;

  /// No description provided for @staffErrorEmailInUse.
  ///
  /// In he, this message translates to:
  /// **'הכתובת הזו שייכת לחשבון אחר. החשבון ההוא לא השתנה. בחרו כתובת אחרת, או המשיכו בלי דוא\"ל.'**
  String get staffErrorEmailInUse;

  /// No description provided for @staffErrorNotCreated.
  ///
  /// In he, this message translates to:
  /// **'החשבון לא נוצר, ולא נשאר ממנו דבר. אפשר לנסות שוב.'**
  String get staffErrorNotCreated;

  /// No description provided for @staffErrorUnfinished.
  ///
  /// In he, this message translates to:
  /// **'החיבור נותק באמצע, ולא ידוע אם החשבון הושלם. נסו שוב כדי להמשיך מאותו מקום. עד אז אין לו גישה של צוות.'**
  String get staffErrorUnfinished;

  /// No description provided for @staffErrorNotAllowed.
  ///
  /// In he, this message translates to:
  /// **'הפעולה לא אושרה. ודאו שנכנסתם בחשבון של מנהל.'**
  String get staffErrorNotAllowed;

  /// No description provided for @staffErrorNetwork.
  ///
  /// In he, this message translates to:
  /// **'השרת לא ענה, ולכן שום דבר לא אושר. בדקו את החיבור ונסו שוב.'**
  String get staffErrorNetwork;

  /// No description provided for @staffLoginLabel.
  ///
  /// In he, this message translates to:
  /// **'קוד עובד או דוא\"ל:'**
  String get staffLoginLabel;

  /// No description provided for @staffLoginRequired.
  ///
  /// In he, this message translates to:
  /// **'יש להזין קוד עובד או דוא\"ל'**
  String get staffLoginRequired;

  /// No description provided for @staffLoginInvalid.
  ///
  /// In he, this message translates to:
  /// **'זה לא נראה כמו קוד עובד (8 תווים) או דוא\"ל'**
  String get staffLoginInvalid;

  /// No description provided for @staffLoginError.
  ///
  /// In he, this message translates to:
  /// **'הקוד, הדוא\"ל או הסיסמה שגויים'**
  String get staffLoginError;

  /// No description provided for @staffResetBody.
  ///
  /// In he, this message translates to:
  /// **'הזינו קוד עובד או דוא\"ל, ונשלח קישור לאיפוס הסיסמה.'**
  String get staffResetBody;

  /// No description provided for @staffResetSent.
  ///
  /// In he, this message translates to:
  /// **'אם יש לחשבון הזה דוא\"ל, נשלח אליו קישור. אם לא מגיע דבר, פנו למנהל.'**
  String get staffResetSent;

  /// No description provided for @firstPasswordTitle.
  ///
  /// In he, this message translates to:
  /// **'כדאי להחליף את הסיסמה'**
  String get firstPasswordTitle;

  /// No description provided for @firstPasswordText.
  ///
  /// In he, this message translates to:
  /// **'נכנסתם עם הסיסמה הראשונה, שגם המנהל ראה. סיסמה שרק אתם מכירים שומרת טוב יותר על החשבון.'**
  String get firstPasswordText;

  /// No description provided for @firstPasswordChange.
  ///
  /// In he, this message translates to:
  /// **'החלפה עכשיו'**
  String get firstPasswordChange;

  /// No description provided for @firstPasswordKeep.
  ///
  /// In he, this message translates to:
  /// **'להשאיר את הסיסמה הזו'**
  String get firstPasswordKeep;

  /// No description provided for @removedAccountTitle.
  ///
  /// In he, this message translates to:
  /// **'החשבון אינו פעיל'**
  String get removedAccountTitle;

  /// No description provided for @removedAccountText.
  ///
  /// In he, this message translates to:
  /// **'המנהל הסיר את הגישה של החשבון הזה. אם זו טעות, פנו למנהל.'**
  String get removedAccountText;

  /// No description provided for @noEmailYet.
  ///
  /// In he, this message translates to:
  /// **'אין דוא\"ל בחשבון'**
  String get noEmailYet;

  /// No description provided for @changeEmailTitle.
  ///
  /// In he, this message translates to:
  /// **'החלפת דוא\"ל'**
  String get changeEmailTitle;

  /// No description provided for @addEmailTitle.
  ///
  /// In he, this message translates to:
  /// **'הוספת דוא\"ל'**
  String get addEmailTitle;

  /// No description provided for @changeEmailText.
  ///
  /// In he, this message translates to:
  /// **'נשלח קישור לכתובת החדשה, והיא תיכנס לתוקף רק אחרי שתפתחו אותו. אחר כך ייתכן שתצטרכו להיכנס שוב. קוד העובד לא משתנה.'**
  String get changeEmailText;

  /// No description provided for @newEmailLabel.
  ///
  /// In he, this message translates to:
  /// **'דוא\"ל חדש:'**
  String get newEmailLabel;

  /// No description provided for @changeEmailButton.
  ///
  /// In he, this message translates to:
  /// **'שליחת קישור'**
  String get changeEmailButton;

  /// No description provided for @changeEmailWaiting.
  ///
  /// In he, this message translates to:
  /// **'ממתין לאישור: {email}. פתחו את הקישור שנשלח לכתובת הזו.'**
  String changeEmailWaiting(String email);

  /// No description provided for @sameEmail.
  ///
  /// In he, this message translates to:
  /// **'זו כבר הכתובת של החשבון'**
  String get sameEmail;

  /// No description provided for @nameHelperStaff.
  ///
  /// In he, this message translates to:
  /// **'עד {max} תווים. גם המנהל רואה את השם'**
  String nameHelperStaff(int max);

  /// No description provided for @driveSafety.
  ///
  /// In he, this message translates to:
  /// **'הנהג לא נוגע בטלפון בזמן נהיגה.'**
  String get driveSafety;

  /// No description provided for @driveChecking.
  ///
  /// In he, this message translates to:
  /// **'{count, plural, =1{ה-AI בודק תמונה אחת…} other{{count} תמונות מחכות לבדיקה של ה-AI…}}'**
  String driveChecking(int count);

  /// No description provided for @driveFound.
  ///
  /// In he, this message translates to:
  /// **'נמצאה תקלה בתמונה האחרונה.'**
  String get driveFound;

  /// No description provided for @driveNoIssue.
  ///
  /// In he, this message translates to:
  /// **'לא נמצאה תקלה בתמונה האחרונה. היא נמחקה.'**
  String get driveNoIssue;

  /// No description provided for @driveNoAnswer.
  ///
  /// In he, this message translates to:
  /// **'{count, plural, =1{ה-AI לא ענה על תמונה אחת. היא מחכה.} other{ה-AI לא ענה על {count} תמונות. הן מחכות.}}'**
  String driveNoAnswer(int count);

  /// No description provided for @drivePhotoNotUsed.
  ///
  /// In he, this message translates to:
  /// **'התמונה האחרונה לא נשמרה. צלמו שוב.'**
  String get drivePhotoNotUsed;

  /// No description provided for @driveMoving.
  ///
  /// In he, this message translates to:
  /// **'הרכב בתנועה: התמונות מצולמות לבד. צילום ידני אפשרי רק בעמידה.'**
  String get driveMoving;

  /// No description provided for @driveNoSignal.
  ///
  /// In he, this message translates to:
  /// **'אין מיקום. מחכים לאות GPS…'**
  String get driveNoSignal;

  /// No description provided for @driveLocationOff.
  ///
  /// In he, this message translates to:
  /// **'שירותי המיקום כבויים. בלי מיקום אי אפשר לצלם.'**
  String get driveLocationOff;

  /// No description provided for @driveLocationDenied.
  ///
  /// In he, this message translates to:
  /// **'אין הרשאת מיקום. בלי מיקום אי אפשר לצלם.'**
  String get driveLocationDenied;

  /// No description provided for @driveCameraOpening.
  ///
  /// In he, this message translates to:
  /// **'המצלמה נפתחת…'**
  String get driveCameraOpening;

  /// No description provided for @driveWaitingForAi.
  ///
  /// In he, this message translates to:
  /// **'יותר מדי תמונות מחכות ל-AI.'**
  String get driveWaitingForAi;

  /// No description provided for @driveDailyLimit.
  ///
  /// In he, this message translates to:
  /// **'צולמו היום {max} תמונות בטלפון הזה, וזה המקסימום ליום. אפשר להמשיך מחר.'**
  String driveDailyLimit(int max);

  /// No description provided for @driveAiQuota.
  ///
  /// In he, this message translates to:
  /// **'המכסה החינמית של ה-AI נגמרה לעכשיו. הצילום נעצר, והתמונות שלא נבדקו מחכות.'**
  String get driveAiQuota;

  /// No description provided for @checkAgain.
  ///
  /// In he, this message translates to:
  /// **'בדיקה נוספת'**
  String get checkAgain;

  /// No description provided for @deleteWaitingPhotos.
  ///
  /// In he, this message translates to:
  /// **'מחיקת התמונות שלא נבדקו'**
  String get deleteWaitingPhotos;

  /// No description provided for @waitingPhotosDeleted.
  ///
  /// In he, this message translates to:
  /// **'התמונות שלא נבדקו נמחקו'**
  String get waitingPhotosDeleted;

  /// No description provided for @noFindings.
  ///
  /// In he, this message translates to:
  /// **'אין ממצאים לאישור'**
  String get noFindings;

  /// No description provided for @noFindingsText.
  ///
  /// In he, this message translates to:
  /// **'תקלות שה-AI ימצא בתמונות מהרכב יחכו כאן.'**
  String get noFindingsText;

  /// No description provided for @findingUnsure.
  ///
  /// In he, this message translates to:
  /// **'ה-AI לא בטוח. בדקו היטב לפני האישור.'**
  String get findingUnsure;

  /// No description provided for @findingAlreadyKnown.
  ///
  /// In he, this message translates to:
  /// **'כבר ידוע: יש כאן תקלה פתוחה מאותו סוג. האישור יצורף אליה.'**
  String get findingAlreadyKnown;

  /// No description provided for @findingNeedsPlace.
  ///
  /// In he, this message translates to:
  /// **'המיקום חסר או לא מדויק. בחרו אותו במפה לפני האישור.'**
  String get findingNeedsPlace;

  /// No description provided for @findingOpenedIssue.
  ///
  /// In he, this message translates to:
  /// **'הממצא אושר ונפתחה תקלה חדשה'**
  String get findingOpenedIssue;

  /// No description provided for @findingJoinedIssue.
  ///
  /// In he, this message translates to:
  /// **'הממצא אושר וצורף לתקלה קיימת'**
  String get findingJoinedIssue;

  /// No description provided for @findingRejected.
  ///
  /// In he, this message translates to:
  /// **'הממצא נדחה והתמונה נמחקה'**
  String get findingRejected;

  /// No description provided for @findingNotSaved.
  ///
  /// In he, this message translates to:
  /// **'לא הצלחנו לשמור. הממצא עדיין מחכה, נסו שוב.'**
  String get findingNotSaved;

  /// No description provided for @findingsWaiting.
  ///
  /// In he, this message translates to:
  /// **'{count, plural, =1{תמונה אחת מחכה לאישור} other{{count} תמונות מחכות לאישור}}'**
  String findingsWaiting(int count);

  /// No description provided for @drivePaused.
  ///
  /// In he, this message translates to:
  /// **'מושהה'**
  String get drivePaused;

  /// No description provided for @driveSkipped.
  ///
  /// In he, this message translates to:
  /// **'{count, plural, =1{תמונה אחת נמחקה בלי בדיקה, כי ה-AI לא הספיק.} other{{count} תמונות נמחקו בלי בדיקה, כי ה-AI לא הספיק.}}'**
  String driveSkipped(int count);

  /// No description provided for @correctFinding.
  ///
  /// In he, this message translates to:
  /// **'תיקון סוג וחומרה'**
  String get correctFinding;

  /// No description provided for @findingCorrected.
  ///
  /// In he, this message translates to:
  /// **'תוקן על ידך'**
  String get findingCorrected;

  /// No description provided for @findingsKept.
  ///
  /// In he, this message translates to:
  /// **'{days, plural, other{תמונות שלא עברת עליהן נשמרות רק בטלפון הזה, מטושטשות, ונמחקות אחרי {days} ימים.}}'**
  String findingsKept(int days);

  /// No description provided for @findingsNotKept.
  ///
  /// In he, this message translates to:
  /// **'לא ניתן לשמור את התמונות בטלפון. כדאי לעבור עליהן לפני סגירת האפליקציה.'**
  String get findingsNotKept;

  /// No description provided for @logoutDeletesTitle.
  ///
  /// In he, this message translates to:
  /// **'להתנתק ולמחוק את התמונות?'**
  String get logoutDeletesTitle;

  /// No description provided for @logoutDeletesMessage.
  ///
  /// In he, this message translates to:
  /// **'{count, plural, =1{תמונה אחת מהנסיעה עוד מחכה לאישור. ההתנתקות תמחק אותה מהטלפון, ואי אפשר לשחזר.} other{{count} תמונות מהנסיעה עוד מחכות לאישור. ההתנתקות תמחק אותן מהטלפון, ואי אפשר לשחזר.}}'**
  String logoutDeletesMessage(int count);

  /// No description provided for @logoutAndDelete.
  ///
  /// In he, this message translates to:
  /// **'התנתקות ומחיקה'**
  String get logoutAndDelete;

  /// No description provided for @reportFixedTooltip.
  ///
  /// In he, this message translates to:
  /// **'אי אפשר לשנות: התקלה כבר תוקנה'**
  String get reportFixedTooltip;

  /// No description provided for @reportTypeLocked.
  ///
  /// In he, this message translates to:
  /// **'אי אפשר לשנות את הסוג, כי ייתכן שיש עוד דיווחים על התקלה הזו. אפשר לשנות את התיאור.'**
  String get reportTypeLocked;

  /// No description provided for @changesNotSaved.
  ///
  /// In he, this message translates to:
  /// **'השינויים לא נשמרו. בדקו את החיבור ונסו שוב.'**
  String get changesNotSaved;

  /// No description provided for @villageMapTitle.
  ///
  /// In he, this message translates to:
  /// **'מפת הכפר'**
  String get villageMapTitle;

  /// No description provided for @noOpenIssues.
  ///
  /// In he, this message translates to:
  /// **'אין תקלות פתוחות בכפר'**
  String get noOpenIssues;

  /// No description provided for @openIssuesShown.
  ///
  /// In he, this message translates to:
  /// **'{count, plural, =1{תקלה פתוחה אחת} other{{count} תקלות פתוחות}}'**
  String openIssuesShown(int count);

  /// No description provided for @seeItToo.
  ///
  /// In he, this message translates to:
  /// **'גם אני רואה את זה'**
  String get seeItToo;

  /// No description provided for @alreadyReported.
  ///
  /// In he, this message translates to:
  /// **'כבר דיווחת'**
  String get alreadyReported;

  /// No description provided for @meTooLabel.
  ///
  /// In he, this message translates to:
  /// **'גם אני'**
  String get meTooLabel;

  /// No description provided for @seenCounted.
  ///
  /// In he, this message translates to:
  /// **'תודה! נספרת, והתקלה נוספה ל\"הדיווחים שלי\".'**
  String get seenCounted;

  /// No description provided for @seenClosed.
  ///
  /// In he, this message translates to:
  /// **'התקלה כבר תוקנה, ולכן לא נספרת.'**
  String get seenClosed;

  /// No description provided for @seenNotConfirmed.
  ///
  /// In he, this message translates to:
  /// **'לא קיבלנו אישור מהשרת. בדקו את החיבור ונסו שוב.'**
  String get seenNotConfirmed;

  /// No description provided for @fixedDaysAgo.
  ///
  /// In he, this message translates to:
  /// **'{days, plural, =0{תוקן היום} =1{תוקן אתמול} =2{תוקן לפני יומיים} other{תוקן לפני {days} ימים}}'**
  String fixedDaysAgo(int days);

  /// No description provided for @beforeLabel.
  ///
  /// In he, this message translates to:
  /// **'לפני'**
  String get beforeLabel;

  /// No description provided for @afterLabel.
  ///
  /// In he, this message translates to:
  /// **'אחרי'**
  String get afterLabel;

  /// No description provided for @beforeAfterHint.
  ///
  /// In he, this message translates to:
  /// **'הזיזו את המחוון כדי להשוות בין לפני לאחרי'**
  String get beforeAfterHint;

  /// No description provided for @beforeAfterValue.
  ///
  /// In he, this message translates to:
  /// **'{percent}% מהתמונה: לפני'**
  String beforeAfterValue(int percent);

  /// No description provided for @beforeAfterUnavailable.
  ///
  /// In he, this message translates to:
  /// **'לא ניתן להציג את התמונות לפני ואחרי. ייתכן שאין חיבור, או שאין תמונות להשוואה.'**
  String get beforeAfterUnavailable;

  /// No description provided for @statusNewsOne.
  ///
  /// In he, this message translates to:
  /// **'עדכון בדיווח שלך: {type}. הסטטוס עכשיו: {status}'**
  String statusNewsOne(String type, String status);

  /// No description provided for @statusNewsMany.
  ///
  /// In he, this message translates to:
  /// **'{count, plural, =2{שני דיווחים שלך התעדכנו} other{{count} דיווחים שלך התעדכנו}}'**
  String statusNewsMany(int count);

  /// No description provided for @statusNewsOpen.
  ///
  /// In he, this message translates to:
  /// **'{count, plural, =1{הצגת הדיווח} other{הצגת הדיווחים}}'**
  String statusNewsOpen(int count);

  /// No description provided for @coverageTitle.
  ///
  /// In he, this message translates to:
  /// **'מפת כיסוי'**
  String get coverageTitle;

  /// No description provided for @coverageSubtitle.
  ///
  /// In he, this message translates to:
  /// **'אילו אזורים נסרקו בנסיעות, ומתי'**
  String get coverageSubtitle;

  /// No description provided for @coverageRecent.
  ///
  /// In he, this message translates to:
  /// **'נסרק ב-7 הימים האחרונים: {count, plural, =1{אזור אחד} other{{count} אזורים}}'**
  String coverageRecent(int count);

  /// No description provided for @coverageAging.
  ///
  /// In he, this message translates to:
  /// **'נסרק לפני 8 עד 14 ימים: {count, plural, =1{אזור אחד} other{{count} אזורים}}'**
  String coverageAging(int count);

  /// No description provided for @coverageOld.
  ///
  /// In he, this message translates to:
  /// **'נסרק לפני יותר מ-14 ימים: {count, plural, =1{אזור אחד} other{{count} אזורים}}'**
  String coverageOld(int count);

  /// No description provided for @coverageNever.
  ///
  /// In he, this message translates to:
  /// **'אזור בלי סימון עוד לא נסרק.'**
  String get coverageNever;

  /// No description provided for @coverageEmpty.
  ///
  /// In he, this message translates to:
  /// **'עוד לא נסרק אף אזור. האזורים יופיעו כאן אחרי נסיעה של הצוות במצב נסיעה.'**
  String get coverageEmpty;

  /// No description provided for @coverageLoadError.
  ///
  /// In he, this message translates to:
  /// **'לא ניתן לטעון את מפת הכיסוי.'**
  String get coverageLoadError;

  /// No description provided for @repairChecking.
  ///
  /// In he, this message translates to:
  /// **'ה-AI בודק את התיקון…'**
  String get repairChecking;

  /// No description provided for @repairCheckingHint.
  ///
  /// In he, this message translates to:
  /// **'עד 10 שניות. בלי תשובה, המשימה נסגרת כרגיל.'**
  String get repairCheckingHint;

  /// No description provided for @repairNotFixedTitle.
  ///
  /// In he, this message translates to:
  /// **'לפי ה-AI, התקלה עוד לא תוקנה'**
  String get repairNotFixedTitle;

  /// No description provided for @repairUnsureTitle.
  ///
  /// In he, this message translates to:
  /// **'ה-AI לא בטוח שהתקלה תוקנה'**
  String get repairUnsureTitle;

  /// No description provided for @repairWarningText.
  ///
  /// In he, this message translates to:
  /// **'ה-AI יכול לטעות, וההחלטה שלך. אפשר לחזור למשימה, או לבחור סיבה ולסגור.'**
  String get repairWarningText;

  /// No description provided for @repairReasonNotVisible.
  ///
  /// In he, this message translates to:
  /// **'התיקון לא נראה בתמונה בגלל זווית או תאורה'**
  String get repairReasonNotVisible;

  /// No description provided for @repairReasonTemporary.
  ///
  /// In he, this message translates to:
  /// **'תיקון זמני'**
  String get repairReasonTemporary;

  /// No description provided for @repairReasonOriginal.
  ///
  /// In he, this message translates to:
  /// **'התמונה המקורית לא מתאימה'**
  String get repairReasonOriginal;

  /// No description provided for @repairReasonOther.
  ///
  /// In he, this message translates to:
  /// **'אחר'**
  String get repairReasonOther;

  /// No description provided for @repairBack.
  ///
  /// In he, this message translates to:
  /// **'חזרה למשימה'**
  String get repairBack;

  /// No description provided for @repairCloseAnyway.
  ///
  /// In he, this message translates to:
  /// **'סגירה בכל זאת'**
  String get repairCloseAnyway;

  /// No description provided for @repairCheckTitle.
  ///
  /// In he, this message translates to:
  /// **'בדיקת התיקון ב-AI'**
  String get repairCheckTitle;

  /// No description provided for @repairResultFixed.
  ///
  /// In he, this message translates to:
  /// **'תוקן'**
  String get repairResultFixed;

  /// No description provided for @repairResultNotFixed.
  ///
  /// In he, this message translates to:
  /// **'לא תוקן'**
  String get repairResultNotFixed;

  /// No description provided for @repairResultUnsure.
  ///
  /// In he, this message translates to:
  /// **'לא בטוח'**
  String get repairResultUnsure;

  /// No description provided for @repairNotVerified.
  ///
  /// In he, this message translates to:
  /// **'לא אומת. המשימה נסגרה בלי תשובה מה-AI.'**
  String get repairNotVerified;

  /// No description provided for @repairConfidence.
  ///
  /// In he, this message translates to:
  /// **'{result} (ביטחון {percent}%)'**
  String repairConfidence(String result, int percent);

  /// No description provided for @repairClosedBecause.
  ///
  /// In he, this message translates to:
  /// **'נסגרה בכל זאת. הסיבה: {reason}'**
  String repairClosedBecause(String reason);

  /// No description provided for @repairNewPhotoUnchecked.
  ///
  /// In he, this message translates to:
  /// **'זו התשובה על תמונה קודמת. התמונה האחרונה לא נבדקה.'**
  String get repairNewPhotoUnchecked;

  /// No description provided for @repairLoadError.
  ///
  /// In he, this message translates to:
  /// **'לא ניתן לטעון את תוצאת הבדיקה.'**
  String get repairLoadError;

  /// No description provided for @problemAction.
  ///
  /// In he, this message translates to:
  /// **'לא ניתן לטפל כעת'**
  String get problemAction;

  /// No description provided for @problemTitle.
  ///
  /// In he, this message translates to:
  /// **'למה לא ניתן לטפל כעת?'**
  String get problemTitle;

  /// No description provided for @problemHint.
  ///
  /// In he, this message translates to:
  /// **'המשימה תצא מהמסלול עד שהמנהל יחליט.'**
  String get problemHint;

  /// No description provided for @problemMissingMaterials.
  ///
  /// In he, this message translates to:
  /// **'חסרים חומרים'**
  String get problemMissingMaterials;

  /// No description provided for @problemContractor.
  ///
  /// In he, this message translates to:
  /// **'נדרש קבלן'**
  String get problemContractor;

  /// No description provided for @problemSafety.
  ///
  /// In he, this message translates to:
  /// **'מפגע בטיחותי'**
  String get problemSafety;

  /// No description provided for @problemWrongPlace.
  ///
  /// In he, this message translates to:
  /// **'המיקום שגוי'**
  String get problemWrongPlace;

  /// No description provided for @problemNotFound.
  ///
  /// In he, this message translates to:
  /// **'לא נמצאה תקלה'**
  String get problemNotFound;

  /// No description provided for @problemOther.
  ///
  /// In he, this message translates to:
  /// **'אחר'**
  String get problemOther;

  /// No description provided for @problemText.
  ///
  /// In he, this message translates to:
  /// **'מה הבעיה?'**
  String get problemText;

  /// No description provided for @problemAddPhoto.
  ///
  /// In he, this message translates to:
  /// **'הוסף תמונה (לא חובה)'**
  String get problemAddPhoto;

  /// No description provided for @problemPhoto.
  ///
  /// In he, this message translates to:
  /// **'תמונת הבעיה'**
  String get problemPhoto;

  /// No description provided for @problemSend.
  ///
  /// In he, this message translates to:
  /// **'שלח למנהל'**
  String get problemSend;

  /// No description provided for @problemSent.
  ///
  /// In he, this message translates to:
  /// **'הבעיה נשלחה למנהל'**
  String get problemSent;

  /// No description provided for @problemAlreadyReported.
  ///
  /// In he, this message translates to:
  /// **'כבר דווחה בעיה במשימה הזו, והיא ממתינה להחלטת המנהל'**
  String get problemAlreadyReported;

  /// No description provided for @problemWaiting.
  ///
  /// In he, this message translates to:
  /// **'המשימה מחוץ למסלול וממתינה להחלטת המנהל'**
  String get problemWaiting;

  /// No description provided for @problemPostponedTo.
  ///
  /// In he, this message translates to:
  /// **'המשימה נדחתה ותחזור למסלול ב-{date}'**
  String problemPostponedTo(String date);

  /// No description provided for @problemByYou.
  ///
  /// In he, this message translates to:
  /// **'דיווחת בעצמך'**
  String get problemByYou;

  /// No description provided for @problemDecide.
  ///
  /// In he, this message translates to:
  /// **'קבל החלטה'**
  String get problemDecide;

  /// No description provided for @problemsLoadError.
  ///
  /// In he, this message translates to:
  /// **'לא ניתן לטעון את המשימות שממתינות להחלטה'**
  String get problemsLoadError;

  /// No description provided for @sectionNeedsDecision.
  ///
  /// In he, this message translates to:
  /// **'דורשות החלטה'**
  String get sectionNeedsDecision;

  /// No description provided for @sectionNeedsDecisionHint.
  ///
  /// In he, this message translates to:
  /// **'הצוות לא יכול היה לטפל בהן. הן מחוץ למסלול עד להחלטה שלך.'**
  String get sectionNeedsDecisionHint;

  /// No description provided for @decisionRoute.
  ///
  /// In he, this message translates to:
  /// **'החזר למסלול עכשיו'**
  String get decisionRoute;

  /// No description provided for @decisionRouteDone.
  ///
  /// In he, this message translates to:
  /// **'המשימה חזרה למסלול'**
  String get decisionRouteDone;

  /// No description provided for @decisionPostpone.
  ///
  /// In he, this message translates to:
  /// **'דחה לתאריך'**
  String get decisionPostpone;

  /// No description provided for @decisionPostponeTitle.
  ///
  /// In he, this message translates to:
  /// **'מתי המשימה תחזור למסלול?'**
  String get decisionPostponeTitle;

  /// No description provided for @decisionNoRepair.
  ///
  /// In he, this message translates to:
  /// **'סגור ללא תיקון'**
  String get decisionNoRepair;

  /// No description provided for @decisionNoRepairTitle.
  ///
  /// In he, this message translates to:
  /// **'לסגור ללא תיקון?'**
  String get decisionNoRepairTitle;

  /// No description provided for @decisionNoRepairText.
  ///
  /// In he, this message translates to:
  /// **'התקלה תיסגר ולא תיספר כתיקון. התושבים יראו \"נבדק, אין צורך בתיקון\". אי אפשר לבטל את הסגירה.'**
  String get decisionNoRepairText;

  /// No description provided for @decisionNoRepairConfirm.
  ///
  /// In he, this message translates to:
  /// **'סגור'**
  String get decisionNoRepairConfirm;

  /// No description provided for @decisionNoRepairDone.
  ///
  /// In he, this message translates to:
  /// **'התקלה נסגרה ללא תיקון'**
  String get decisionNoRepairDone;

  /// No description provided for @decisionNotConfirmed.
  ///
  /// In he, this message translates to:
  /// **'ההחלטה לא אושרה בשרת. בדוק את החיבור ונסה שוב'**
  String get decisionNotConfirmed;

  /// No description provided for @decisionChangedMeanwhile.
  ///
  /// In he, this message translates to:
  /// **'המצב השתנה בינתיים, וההחלטה לא נשמרה. בדוק את הרשימה'**
  String get decisionChangedMeanwhile;

  /// No description provided for @statusNoRepair.
  ///
  /// In he, this message translates to:
  /// **'נבדק, אין צורך בתיקון'**
  String get statusNoRepair;

  /// No description provided for @reportNoRepairTooltip.
  ///
  /// In he, this message translates to:
  /// **'אי אפשר לשנות: התקלה נבדקה ונסגרה'**
  String get reportNoRepairTooltip;

  /// No description provided for @routeLeftOut.
  ///
  /// In he, this message translates to:
  /// **'{count, plural, =1{משימה אחת מחוץ למסלול בגלל בעיה שדווחה} other{{count} משימות מחוץ למסלול בגלל בעיות שדווחו}}'**
  String routeLeftOut(int count);

  /// No description provided for @deleteAccountTitle.
  ///
  /// In he, this message translates to:
  /// **'מחיקת החשבון'**
  String get deleteAccountTitle;

  /// No description provided for @deleteAccountOpen.
  ///
  /// In he, this message translates to:
  /// **'מחיקת החשבון שלי'**
  String get deleteAccountOpen;

  /// No description provided for @staffAccountClosedByManagement.
  ///
  /// In he, this message translates to:
  /// **'חשבון של צוות או של מנהל נסגר רק על ידי ההנהלה. פנו למנהל המחלקה.'**
  String get staffAccountClosedByManagement;

  /// No description provided for @deletedTitle.
  ///
  /// In he, this message translates to:
  /// **'מה נמחק'**
  String get deletedTitle;

  /// No description provided for @deletedAccount.
  ///
  /// In he, this message translates to:
  /// **'החשבון: הדוא\"ל, השם, הסיסמה והרשימה של \"גם אני רואה את זה\"'**
  String get deletedAccount;

  /// No description provided for @deletedTexts.
  ///
  /// In he, this message translates to:
  /// **'הטקסט שכתבתם בדיווחים שלכם'**
  String get deletedTexts;

  /// No description provided for @deletedPhone.
  ///
  /// In he, this message translates to:
  /// **'מה שהאפליקציה שמרה עליכם בטלפון הזה, כולל דיווחים שעוד לא נשלחו'**
  String get deletedPhone;

  /// No description provided for @keptTitle.
  ///
  /// In he, this message translates to:
  /// **'מה נשאר'**
  String get keptTitle;

  /// No description provided for @keptIssues.
  ///
  /// In he, this message translates to:
  /// **'התקלות שדיווחתם עליהן, עם המיקום, הסוג והתמונות המטושטשות'**
  String get keptIssues;

  /// No description provided for @keptCount.
  ///
  /// In he, this message translates to:
  /// **'מספר המדווחים על כל תקלה'**
  String get keptCount;

  /// No description provided for @keptWhy.
  ///
  /// In he, this message translates to:
  /// **'הכפר צריך אותם כדי לתקן. השם והדוא\"ל שלכם לא מופיעים בהם.'**
  String get keptWhy;

  /// No description provided for @deleteUnsentWarning.
  ///
  /// In he, this message translates to:
  /// **'{count, plural, =1{דיווח אחד עוד לא נשלח. אם תמחקו את החשבון עכשיו, הוא עלול להימחק. כדי לשלוח אותו, חזרו וחכו לחיבור.} other{{count} דיווחים עוד לא נשלחו. אם תמחקו את החשבון עכשיו, הם עלולים להימחק. כדי לשלוח אותם, חזרו וחכו לחיבור.}}'**
  String deleteUnsentWarning(int count);

  /// No description provided for @confirmIdentityTitle.
  ///
  /// In he, this message translates to:
  /// **'אימות לפני המחיקה'**
  String get confirmIdentityTitle;

  /// No description provided for @confirmWithGoogle.
  ///
  /// In he, this message translates to:
  /// **'כדי להמשיך, בחרו שוב את חשבון Google המחובר.'**
  String get confirmWithGoogle;

  /// No description provided for @deleteAccountButton.
  ///
  /// In he, this message translates to:
  /// **'המשך למחיקה'**
  String get deleteAccountButton;

  /// No description provided for @deleteAccountConfirmTitle.
  ///
  /// In he, this message translates to:
  /// **'למחוק את החשבון לתמיד?'**
  String get deleteAccountConfirmTitle;

  /// No description provided for @deleteAccountConfirmBody.
  ///
  /// In he, this message translates to:
  /// **'אי אפשר לבטל את המחיקה או לשחזר את החשבון.'**
  String get deleteAccountConfirmBody;

  /// No description provided for @deleteAccountConfirm.
  ///
  /// In he, this message translates to:
  /// **'מחיקה לתמיד'**
  String get deleteAccountConfirm;

  /// No description provided for @accountDeleted.
  ///
  /// In he, this message translates to:
  /// **'החשבון נמחק'**
  String get accountDeleted;

  /// No description provided for @deletionUnfinished.
  ///
  /// In he, this message translates to:
  /// **'המחיקה התחילה ולא הסתיימה. בדקו את החיבור ומחקו שוב.'**
  String get deletionUnfinished;

  /// No description provided for @identityExpired.
  ///
  /// In he, this message translates to:
  /// **'עבר יותר מדי זמן. אמתו שוב והמשיכו.'**
  String get identityExpired;

  /// No description provided for @shiftStartTitle.
  ///
  /// In he, this message translates to:
  /// **'פתיחת משמרת'**
  String get shiftStartTitle;

  /// No description provided for @startShift.
  ///
  /// In he, this message translates to:
  /// **'התחל משמרת'**
  String get startShift;

  /// No description provided for @endShift.
  ///
  /// In he, this message translates to:
  /// **'סיום משמרת'**
  String get endShift;

  /// No description provided for @endShiftTitle.
  ///
  /// In he, this message translates to:
  /// **'לסיים את המשמרת?'**
  String get endShiftTitle;

  /// No description provided for @endShiftMessage.
  ///
  /// In he, this message translates to:
  /// **'משימות פתוחות יישארו במסלול. הסימונים של מה שנלקח יימחקו.'**
  String get endShiftMessage;

  /// No description provided for @shiftOnlyOnPhone.
  ///
  /// In he, this message translates to:
  /// **'המשמרת נשמרת רק בטלפון הזה, ואינה רישום של שעות עבודה.'**
  String get shiftOnlyOnPhone;

  /// No description provided for @shiftTasks.
  ///
  /// In he, this message translates to:
  /// **'משימות'**
  String get shiftTasks;

  /// No description provided for @shiftUrgent.
  ///
  /// In he, this message translates to:
  /// **'דחופות'**
  String get shiftUrgent;

  /// No description provided for @shiftKm.
  ///
  /// In he, this message translates to:
  /// **'ק\"מ (משוער)'**
  String get shiftKm;

  /// No description provided for @shiftHours.
  ///
  /// In he, this message translates to:
  /// **'שעות (משוער)'**
  String get shiftHours;

  /// No description provided for @routeMayBeOld.
  ///
  /// In he, this message translates to:
  /// **'אין חיבור. זה המסלול האחרון שנטען, ואולי הוא אינו מעודכן.'**
  String get routeMayBeOld;

  /// No description provided for @noSavedTasks.
  ///
  /// In he, this message translates to:
  /// **'אין חיבור, ובטלפון אין משימות שמורות.'**
  String get noSavedTasks;

  /// No description provided for @materialsTitle.
  ///
  /// In he, this message translates to:
  /// **'מה לקחת'**
  String get materialsTitle;

  /// No description provided for @materialsEstimate.
  ///
  /// In he, this message translates to:
  /// **'הכמויות הן הערכה. סמנו מה כבר נלקח. כלי עבודה, למשל סולם, אינם ברשימה.'**
  String get materialsEstimate;

  /// No description provided for @materialForTasks.
  ///
  /// In he, this message translates to:
  /// **'{count, plural, =1{למשימה אחת} other{ל-{count} משימות}}: {type}'**
  String materialForTasks(String type, int count);

  /// No description provided for @materialsOther.
  ///
  /// In he, this message translates to:
  /// **'{count, plural, =1{למשימה אחת מסוג \"אחר\" אין רשימת חומרים. כדאי לבדוק את פרטי המשימה.} other{ל-{count} משימות מסוג \"אחר\" אין רשימת חומרים. כדאי לבדוק את פרטי המשימות.}}'**
  String materialsOther(int count);

  /// No description provided for @unitBag25kg.
  ///
  /// In he, this message translates to:
  /// **'{count, plural, =1{שק אחד של 25 ק\"ג} other{{count} שקים של 25 ק\"ג}}'**
  String unitBag25kg(int count);

  /// No description provided for @unitLitre.
  ///
  /// In he, this message translates to:
  /// **'{count, plural, =1{ליטר אחד} other{{count} ליטר}}'**
  String unitLitre(int count);

  /// No description provided for @unitPiece.
  ///
  /// In he, this message translates to:
  /// **'{count, plural, =1{יחידה אחת} other{{count} יחידות}}'**
  String unitPiece(int count);

  /// No description provided for @unitPair.
  ///
  /// In he, this message translates to:
  /// **'{count, plural, =1{זוג אחד} other{{count} זוגות}}'**
  String unitPair(int count);

  /// No description provided for @materialColdAsphalt.
  ///
  /// In he, this message translates to:
  /// **'אספלט קר'**
  String get materialColdAsphalt;

  /// No description provided for @materialBitumenPrimer.
  ///
  /// In he, this message translates to:
  /// **'פריימר ביטומני'**
  String get materialBitumenPrimer;

  /// No description provided for @materialStreetBulb.
  ///
  /// In he, this message translates to:
  /// **'נורה לפנס רחוב'**
  String get materialStreetBulb;

  /// No description provided for @materialLampFuse.
  ///
  /// In he, this message translates to:
  /// **'נתיך לפנס רחוב'**
  String get materialLampFuse;

  /// No description provided for @materialWasteBags.
  ///
  /// In he, this message translates to:
  /// **'שקי פסולת חזקים'**
  String get materialWasteBags;

  /// No description provided for @materialDisposableGloves.
  ///
  /// In he, this message translates to:
  /// **'כפפות חד-פעמיות'**
  String get materialDisposableGloves;

  /// No description provided for @materialPavingStones.
  ///
  /// In he, this message translates to:
  /// **'אבנים משתלבות'**
  String get materialPavingStones;

  /// No description provided for @materialBeddingSand.
  ///
  /// In he, this message translates to:
  /// **'חול למצע'**
  String get materialBeddingSand;

  /// No description provided for @materialConcreteMix.
  ///
  /// In he, this message translates to:
  /// **'תערובת בטון יבשה'**
  String get materialConcreteMix;

  /// No description provided for @metricsNowTitle.
  ///
  /// In he, this message translates to:
  /// **'עכשיו'**
  String get metricsNowTitle;

  /// No description provided for @metricsPeriodTitle.
  ///
  /// In he, this message translates to:
  /// **'לתקופה'**
  String get metricsPeriodTitle;

  /// No description provided for @periodLast7Days.
  ///
  /// In he, this message translates to:
  /// **'7 הימים האחרונים'**
  String get periodLast7Days;

  /// No description provided for @periodLast30Days.
  ///
  /// In he, this message translates to:
  /// **'30 הימים האחרונים'**
  String get periodLast30Days;

  /// No description provided for @periodThisMonth.
  ///
  /// In he, this message translates to:
  /// **'החודש'**
  String get periodThisMonth;

  /// No description provided for @periodOwnDates.
  ///
  /// In he, this message translates to:
  /// **'בחירת תאריכים'**
  String get periodOwnDates;

  /// No description provided for @periodFrom.
  ///
  /// In he, this message translates to:
  /// **'מתאריך'**
  String get periodFrom;

  /// No description provided for @periodTo.
  ///
  /// In he, this message translates to:
  /// **'עד תאריך'**
  String get periodTo;

  /// No description provided for @periodDates.
  ///
  /// In he, this message translates to:
  /// **'{first} עד {last}'**
  String periodDates(String first, String last);

  /// No description provided for @periodNoData.
  ///
  /// In he, this message translates to:
  /// **'אין נתונים לתקופה זו'**
  String get periodNoData;

  /// No description provided for @periodOpened.
  ///
  /// In he, this message translates to:
  /// **'נפתחו'**
  String get periodOpened;

  /// No description provided for @periodFixed.
  ///
  /// In he, this message translates to:
  /// **'תוקנו'**
  String get periodFixed;

  /// No description provided for @periodNoRepair.
  ///
  /// In he, this message translates to:
  /// **'נסגרו ללא תיקון'**
  String get periodNoRepair;

  /// No description provided for @periodNoRepairNote.
  ///
  /// In he, this message translates to:
  /// **'לא נספרו כתוקנו'**
  String get periodNoRepairNote;

  /// No description provided for @periodResponse.
  ///
  /// In he, this message translates to:
  /// **'זמן תגובה ממוצע'**
  String get periodResponse;

  /// No description provided for @periodResponseDays.
  ///
  /// In he, this message translates to:
  /// **'זמן תגובה ממוצע (ימים)'**
  String get periodResponseDays;

  /// No description provided for @periodResponseHours.
  ///
  /// In he, this message translates to:
  /// **'זמן תגובה ממוצע (שעות)'**
  String get periodResponseHours;

  /// No description provided for @periodLessThan.
  ///
  /// In he, this message translates to:
  /// **'פחות מ-{value}'**
  String periodLessThan(String value);

  /// No description provided for @periodNothingFixed.
  ///
  /// In he, this message translates to:
  /// **'לא תוקנו תקלות בתקופה זו'**
  String get periodNothingFixed;

  /// No description provided for @periodNotMeasured.
  ///
  /// In he, this message translates to:
  /// **'זמן הסגירה עדיין לא ידוע'**
  String get periodNotMeasured;

  /// No description provided for @periodMeasured.
  ///
  /// In he, this message translates to:
  /// **'{count, plural, one{מהפתיחה עד התיקון, לפי תקלה אחת} other{מהפתיחה עד התיקון, לפי {count} תקלות}}'**
  String periodMeasured(int count);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en', 'he'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
    case 'he':
      return AppLocalizationsHe();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
