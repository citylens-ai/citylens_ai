// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appName => 'CityLens AI';

  @override
  String get languageNameNative => 'العربية';

  @override
  String get demoNoBackend => 'عرض تجريبي فقط – لا يوجد خادم بعد';

  @override
  String get appLogoLabel => 'شعار CityLens AI';

  @override
  String get loginTagline => 'عين ذكية لصيانة البلدة';

  @override
  String get aiSuggestion => 'اقتراح الذكاء الاصطناعي';

  @override
  String get aiDetection => 'اكتشاف الذكاء الاصطناعي';

  @override
  String get emailLabel => 'البريد الإلكتروني:';

  @override
  String get emailHint => 'name@example.com';

  @override
  String get passwordLabel => 'كلمة المرور:';

  @override
  String get showPassword => 'إظهار كلمة المرور';

  @override
  String get hidePassword => 'إخفاء كلمة المرور';

  @override
  String get rememberMe => 'تذكّرني';

  @override
  String signedOutInactive(int days) {
    return 'لم تستخدم التطبيق منذ $days يومًا، لذلك يجب تسجيل الدخول مرة أخرى.';
  }

  @override
  String get forgotPassword => 'نسيت كلمة المرور؟';

  @override
  String get createAccount => 'ليس لديك حساب؟ إنشاء حساب';

  @override
  String get emailRequired => 'أدخل البريد الإلكتروني';

  @override
  String get emailInvalid => 'عنوان البريد الإلكتروني غير صالح';

  @override
  String get passwordRequired => 'أدخل كلمة المرور';

  @override
  String passwordTooShort(int min) {
    return 'يجب أن تحتوي كلمة المرور على $min أحرف على الأقل';
  }

  @override
  String passwordHelper(int min) {
    return '$min أحرف على الأقل';
  }

  @override
  String get passwordsDoNotMatch => 'كلمتا المرور غير متطابقتين';

  @override
  String get authErrorInvalidCredentials =>
      'البريد الإلكتروني أو كلمة المرور غير صحيحة';

  @override
  String get authErrorEmailInUse => 'يوجد حساب بهذا البريد الإلكتروني بالفعل';

  @override
  String get authErrorWeakPassword => 'كلمة المرور ضعيفة جدًا';

  @override
  String get authErrorTooManyRequests =>
      'محاولات كثيرة جدًا. حاول مرة أخرى بعد بضع دقائق';

  @override
  String get authErrorNetwork =>
      'لا يوجد اتصال بالإنترنت. تحقق من الاتصال وحاول مرة أخرى';

  @override
  String get authErrorUnknown => 'حدث خطأ ما. حاول مرة أخرى';

  @override
  String get signUpTitle => 'إنشاء حساب';

  @override
  String get signUpIntro =>
      'يُفتح الحساب الجديد كساكن. يحصل الطاقم والمديرون على الصلاحية من المجلس.';

  @override
  String get confirmPasswordLabel => 'تأكيد كلمة المرور:';

  @override
  String get signUpButton => 'إنشاء الحساب';

  @override
  String get haveAccount => 'لديك حساب بالفعل؟ تسجيل الدخول';

  @override
  String get resetPasswordTitle => 'إعادة تعيين كلمة المرور';

  @override
  String get resetPasswordBody =>
      'سنرسل رابط إعادة تعيين كلمة المرور إلى بريدك الإلكتروني.';

  @override
  String get sendResetLink => 'أرسل الرابط';

  @override
  String get resetLinkSent =>
      'إذا كان هناك حساب بهذا البريد الإلكتروني، فقد أرسلنا إليه رابط إعادة التعيين';

  @override
  String get login => 'دخول';

  @override
  String get loginHomeHint => 'الشاشة الرئيسية تُحدَّد حسب دور الحساب';

  @override
  String get roleResident => 'ساكن';

  @override
  String get roleCrew => 'طاقم';

  @override
  String get roleManager => 'مدير';

  @override
  String get chooseRole => 'من يستخدم التطبيق؟';

  @override
  String get roleResidentAbout => 'الإبلاغ عن الأعطال ومتابعة معالجتها';

  @override
  String get roleCrewAbout => 'مسار اليوم والملاحة وإغلاق المهام';

  @override
  String get roleManagerAbout => 'غرفة العمليات والمؤشرات والأولويات';

  @override
  String get staffAccountsNote => 'تفتح الإدارة حسابات الطاقم والمديرين.';

  @override
  String get or => 'أو';

  @override
  String get continueWithGoogle => 'المتابعة باستخدام Google';

  @override
  String get googlePasswordHint =>
      'لديك كلمة مرور؟ سجّل الدخول بها أولًا، ثم اربط Google من المنطقة الشخصية.';

  @override
  String get googleCancelled => 'لم يكتمل تسجيل الدخول باستخدام Google';

  @override
  String get googleUnavailable =>
      'لا يمكن استخدام Google على هذا الجهاز. يمكنك الدخول بالبريد الإلكتروني وكلمة المرور';

  @override
  String get accountDisabled => 'هذا الحساب معطّل. تواصل مع الإدارة';

  @override
  String get accountHasPassword =>
      'لهذا البريد حساب بكلمة مرور. سجّل الدخول بها، ثم اربط Google من المنطقة الشخصية';

  @override
  String signedInAs(String role) {
    String _temp0 = intl.Intl.selectLogic(role, {
      'crew': 'دخلت إلى حساب طاقم',
      'manager': 'دخلت إلى حساب مدير',
      'other': 'دخلت إلى حساب ساكن',
    });
    return '$_temp0';
  }

  @override
  String get menuLanguage => 'اللغة';

  @override
  String get appearanceTitle => 'المظهر';

  @override
  String get appearanceLight => 'فاتح';

  @override
  String get appearanceDark => 'داكن';

  @override
  String get appearanceSystem => 'حسب إعدادات الهاتف';

  @override
  String get switchToLight => 'التبديل إلى الوضع الفاتح';

  @override
  String get switchToDark => 'التبديل إلى الوضع الداكن';

  @override
  String get logout => 'تسجيل الخروج';

  @override
  String get profileTitle => 'المنطقة الشخصية';

  @override
  String get profileDetailsTitle => 'بياناتي';

  @override
  String get roleLabel => 'الدور:';

  @override
  String get nameLabel => 'الاسم:';

  @override
  String nameHelper(int max) {
    return 'حتى $max حرفًا. الاسم يظهر لك فقط';
  }

  @override
  String nameTooLong(int max) {
    return 'الاسم طويل جدًا: حتى $max حرفًا';
  }

  @override
  String get saveName => 'احفظ الاسم';

  @override
  String get nameSaved => 'تم حفظ الاسم';

  @override
  String get nameRemoved => 'تمت إزالة الاسم';

  @override
  String get namePending =>
      'لا يوجد رد من الخادم. سيُحفظ الاسم عند عودة الاتصال';

  @override
  String get changePasswordTitle => 'تغيير كلمة المرور';

  @override
  String get currentPasswordLabel => 'كلمة المرور الحالية:';

  @override
  String get newPasswordLabel => 'كلمة المرور الجديدة:';

  @override
  String get repeatNewPasswordLabel => 'أعد كتابة كلمة المرور الجديدة:';

  @override
  String get changePasswordButton => 'غيّر كلمة المرور';

  @override
  String get passwordChanged => 'تم تغيير كلمة المرور';

  @override
  String get changePasswordNote =>
      'ستحتاج الأجهزة الأخرى إلى تسجيل الدخول من جديد بكلمة المرور الجديدة.';

  @override
  String get authErrorWrongCurrentPassword => 'كلمة المرور الحالية غير صحيحة';

  @override
  String get verifyEmailTitle => 'تأكيد البريد الإلكتروني';

  @override
  String get verifyEmailBody =>
      'تأكيد العنوان يحمي كلمة مرورك. التطبيق يعمل أيضًا بدون التأكيد.';

  @override
  String get verifyEmailButton => 'أرسل رابط التأكيد';

  @override
  String verifyEmailWait(int seconds) {
    return 'يمكن الإرسال مرة أخرى بعد $seconds ثانية';
  }

  @override
  String get verifyEmailSent =>
      'أُرسل بريد يحتوي على رابط. افتح الرابط ثم عد إلى التطبيق. لم يصل؟ تحقق من البريد غير المرغوب فيه.';

  @override
  String get emailVerified => 'البريد الإلكتروني مؤكَّد';

  @override
  String get connectGoogle => 'ربط Google';

  @override
  String get connectGoogleBody =>
      'بعد الربط يمكن الدخول أيضًا باستخدام Google. كلمة المرور تبقى تعمل.';

  @override
  String get googleConnected =>
      'حساب Google مرتبط. يمكن الدخول به أو بكلمة المرور';

  @override
  String get googleInUse => 'حساب Google هذا مرتبط بحساب آخر';

  @override
  String get googleOtherAccount =>
      'اخترت حساب Google آخر. اختر الحساب المرتبط هنا';

  @override
  String get addPasswordTitle => 'إضافة كلمة مرور';

  @override
  String get addPasswordBody =>
      'لا توجد كلمة مرور لحسابك، والدخول يتم باستخدام Google. يمكنك إضافة كلمة مرور، وسيبقى Google يعمل. يجب اختيار حساب Google مرة أخرى.';

  @override
  String get addPasswordButton => 'اختر حساب Google وأضف';

  @override
  String get passwordAdded => 'تمت إضافة كلمة المرور';

  @override
  String get typePothole => 'حفرة في الشارع';

  @override
  String get typeBrokenLight => 'عمود إنارة معطّل';

  @override
  String get typeWaste => 'نفايات';

  @override
  String get typeBrokenSidewalk => 'رصيف مكسور';

  @override
  String get typeOther => 'أخرى';

  @override
  String get statusReceived => 'تم الاستلام';

  @override
  String get statusPlanned => 'مخطَّط';

  @override
  String get statusFixed => 'تم الإصلاح';

  @override
  String get typeLabel => 'النوع';

  @override
  String get severityLabel => 'الخطورة';

  @override
  String get statusLabel => 'الحالة';

  @override
  String severityValue(int level) {
    return 'الخطورة $level';
  }

  @override
  String reportersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مُبلِّغ',
      many: '$count مُبلِّغًا',
      few: '$count مُبلِّغين',
      two: 'مُبلِّغان',
      one: 'مُبلِّغ واحد',
    );
    return '$_temp0';
  }

  @override
  String get map => 'خريطة';

  @override
  String get dailyRouteTitle => 'مسار اليوم';

  @override
  String routeSummary(int tasks, int km, String duration) {
    return '$tasks مهام · $km كم · $duration ساعات';
  }

  @override
  String get startDrive => 'ابدأ القيادة';

  @override
  String get driveModeTitle => 'وضع القيادة';

  @override
  String get driveActive => 'نشط';

  @override
  String captureEvery(int meters) {
    return 'يلتقط صورة كل $meters متر';
  }

  @override
  String driveCounters(int captured, int detected) {
    return 'التُقطت: $captured · اكتُشفت: $detected';
  }

  @override
  String get captureNow => 'صوّر\nالآن';

  @override
  String get endDrive => 'إنهاء القيادة';

  @override
  String get endDriveTitle => 'إنهاء القيادة؟';

  @override
  String get endDriveMessage =>
      'سيتوقف التصوير التلقائي. بعدها تراجع ما عُثر عليه، وتوافق على كل بند أو ترفضه.';

  @override
  String get detectionsReviewTitle => 'الأعطال المكتشفة';

  @override
  String detectionCounter(int current, int total) {
    return '$current من $total';
  }

  @override
  String get approve => 'موافقة';

  @override
  String get reject => 'رفض';

  @override
  String get nextDetection => 'الاكتشاف التالي';

  @override
  String get finishAndReturn => 'إنهاء والعودة إلى المسار';

  @override
  String get taskDetailsTitle => 'تفاصيل المهمة';

  @override
  String get issuePhotos => 'صور العطل';

  @override
  String openedDaysAgo(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'فُتح قبل $days يوم',
      many: 'فُتح قبل $days يومًا',
      few: 'فُتح قبل $days أيام',
      two: 'فُتح قبل يومين',
      one: 'فُتح قبل يوم',
      zero: 'فُتح اليوم',
    );
    return '$_temp0';
  }

  @override
  String get navigateToTask => 'الملاحة إلى المهمة';

  @override
  String get takeAfterPhoto => 'التقط صورة \"بعد\"';

  @override
  String get closingTitle => 'إغلاق المهمة';

  @override
  String get closeTask => 'أغلق المهمة';

  @override
  String get taskNotFound => 'لم يتم العثور على المهمة. ربما حُذفت.';

  @override
  String get taskLoadError =>
      'تعذّر تحميل المهمة. تحقّق من الاتصال وحاول مرة أخرى.';

  @override
  String openedOn(String date) {
    return 'فُتح في $date';
  }

  @override
  String fromResidents(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'من السكان',
      one: 'من الساكن',
    );
    return '$_temp0';
  }

  @override
  String get originalPhoto => 'الصورة الأصلية';

  @override
  String get noOriginalPhoto => 'لا توجد صورة أصلية لهذا العطل';

  @override
  String get originalPhotoLoadError => 'تعذّر تحميل الصورة';

  @override
  String get afterPhoto => 'صورة \"بعد\"';

  @override
  String get retakeAfterPhoto => 'التقط مرة أخرى';

  @override
  String get closeNeedsAfterPhoto => 'لإغلاق المهمة، التقط أولًا صورة \"بعد\"';

  @override
  String get taskClosedSent => 'أُغلقت المهمة';

  @override
  String get taskClosedPending =>
      'أُغلقت المهمة. بانتظار الإرسال: ستُرسل عند عودة الاتصال';

  @override
  String get closeFailed => 'تعذّر إغلاق المهمة. حاول مرة أخرى';

  @override
  String get taskAlreadyClosed => 'أُغلقت المهمة';

  @override
  String closedOn(String date) {
    return 'أُغلقت في $date';
  }

  @override
  String get afterPhotoCameraTitle => 'تصوير صورة \"بعد\"';

  @override
  String get capturePhoto => 'التقط';

  @override
  String get hideGhostPhoto => 'إخفاء الصورة';

  @override
  String get showGhostPhoto => 'إظهار الصورة';

  @override
  String get noGhostPhoto => 'لا توجد صورة أصلية للمقارنة';

  @override
  String get cameraPermissionDenied =>
      'لا يوجد إذن للكاميرا. يمكن منحه من إعدادات الهاتف.';

  @override
  String get cameraFailed => 'تعذّر فتح الكاميرا';

  @override
  String get tryAgain => 'حاول مرة أخرى';

  @override
  String get photoProcessingFailed => 'تعذّرت معالجة الصورة. التقط مرة أخرى';

  @override
  String get taskClosed => 'تم إغلاق المهمة (عرض تجريبي)';

  @override
  String get cantHandleNow => 'لا يمكن المعالجة الآن';

  @override
  String get newReportTitle => 'بلاغ جديد';

  @override
  String get cameraPreview => 'معاينة الكاميرا\nثم الصورة الملتقطة';

  @override
  String get descriptionLabel => 'الوصف';

  @override
  String get editDescription => 'تعديل الوصف';

  @override
  String get locationDetected => 'تم تحديد الموقع';

  @override
  String get changeLocation => 'تغيير';

  @override
  String get pickLocationTitle => 'اختيار الموقع';

  @override
  String get pickLocationHint =>
      'حرّك الخريطة حتى يكون الدبوس فوق المشكلة تمامًا';

  @override
  String get confirmLocation => 'تأكيد الموقع';

  @override
  String get pickLocationMapLabel =>
      'خريطة لاختيار الموقع. الدبوس في المنتصف يحدد موقع المشكلة.';

  @override
  String get zoomIn => 'تكبير الخريطة';

  @override
  String get zoomOut => 'تصغير الخريطة';

  @override
  String get reportDetailsTitle => 'تفاصيل العطل';

  @override
  String get sendReport => 'أرسل البلاغ';

  @override
  String get reportSent => 'تم إرسال البلاغ (عرض تجريبي)';

  @override
  String get myReportsTitle => 'بلاغاتي';

  @override
  String get reportActionsTooltip => 'إجراءات البلاغ';

  @override
  String get editAction => 'تعديل';

  @override
  String get deleteAction => 'حذف';

  @override
  String get deleteReportTitle => 'حذف البلاغ؟';

  @override
  String get deleteReportMessage => 'سيُحذف البلاغ من قائمتك.';

  @override
  String get cancel => 'إلغاء';

  @override
  String get undo => 'تراجع';

  @override
  String get reportDeleted => 'تم حذف البلاغ';

  @override
  String get changesSaved => 'تم حفظ التغييرات';

  @override
  String get reportLockedTooltip =>
      'لا يمكن التعديل: الطاقم يعالج البلاغ بالفعل';

  @override
  String get editReportTitle => 'تعديل البلاغ';

  @override
  String get saveChanges => 'احفظ التغييرات';

  @override
  String get fixedFieldsHint =>
      'لا يمكن تغيير الصورة والموقع. إذا كانا غير صحيحين، أرسل بلاغًا جديدًا.';

  @override
  String get dashboardTitle => 'غرفة العمليات';

  @override
  String get metricOpen => 'مفتوحة';

  @override
  String get tabLiveMap => 'الخريطة الحية';

  @override
  String get tabStatus => 'الحالة والمهام';

  @override
  String get tabMetrics => 'المؤشرات';

  @override
  String get issuesLoadError => 'تعذّر تحميل الأعطال. تحقّق من الاتصال.';

  @override
  String filterChipLabel(String label, String value) {
    return '$label: $value';
  }

  @override
  String get filterAll => 'الكل';

  @override
  String severityAtLeast(int level) {
    return '$level فما فوق';
  }

  @override
  String get statusOpen => 'مفتوحة';

  @override
  String get noIssuesYet => 'لا توجد أعطال بعد';

  @override
  String get noMatchingIssues => 'لا توجد أعطال مطابقة';

  @override
  String get clearFilter => 'مسح التصفية';

  @override
  String issuesShown(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count عطل',
      many: '$count عطلًا',
      few: '$count أعطال',
      two: 'عطلان',
      one: 'عطل واحد',
      zero: 'لا أعطال',
    );
    return '$_temp0';
  }

  @override
  String get urgentBadge => 'عاجل';

  @override
  String get markUrgentAction => 'ضع علامة عاجل';

  @override
  String get cancelUrgentAction => 'إلغاء علامة العاجل';

  @override
  String get markedUrgent => 'تم وضع علامة عاجل على العطل';

  @override
  String get urgentCancelled => 'أُلغيت علامة العاجل';

  @override
  String get urgentFailed => 'تعذّر التحديث. حاول مرة أخرى';

  @override
  String get sectionPlanned => 'المخطَّطة';

  @override
  String get sectionPlannedHint =>
      'وافق المدير على معالجتها. هذا ليس موعدًا: ترتيب العمل يحدده مسار اليوم.';

  @override
  String get sectionReceived => 'مستلَمة ولم تُخطَّط بعد';

  @override
  String get sectionReceivedHint =>
      'قد تظهر في مسار اليوم أيضًا أعطال لم تُخطَّط بعد.';

  @override
  String get noPlanned => 'لا توجد أعطال مخطَّطة';

  @override
  String get noRecentlyFixed => 'لم تُصلَح أعطال في آخر 7 أيام';

  @override
  String get noReceived => 'لا توجد أعطال تنتظر التخطيط';

  @override
  String get markPlannedAction => 'ضع علامة مخطَّط';

  @override
  String get unplanAction => 'أعد إلى \"تم الاستلام\"';

  @override
  String get markedPlanned => 'تم وضع علامة مخطَّط على العطل';

  @override
  String get unplanned => 'عاد العطل إلى حالة \"تم الاستلام\"';

  @override
  String get updateWaiting =>
      'حُفظ التغيير على الهاتف، وسيُرسل عند عودة الاتصال';

  @override
  String get issueClosedMeanwhile =>
      'أُغلق العطل بالفعل، لذلك لم يُحفظ التغيير';

  @override
  String get trendTitle => 'فُتحت وأُصلحت في آخر 7 أيام';

  @override
  String trendOpened(int count) {
    return 'فُتحت: $count';
  }

  @override
  String trendFixed(int count) {
    return 'أُصلحت: $count';
  }

  @override
  String trendDay(String day, int opened, int fixed) {
    return '$day: فُتحت $opened، أُصلحت $fixed';
  }

  @override
  String get metricUrgent => 'عاجلة';

  @override
  String get metricFixed7Days => 'أُصلحت في آخر 7 أيام';

  @override
  String get metricAvgWaiting => 'متوسط أيام الانتظار';

  @override
  String get openByTypeTitle => 'الأعطال المفتوحة حسب النوع';

  @override
  String get takePhoto => 'التقط صورة';

  @override
  String get takePhotoHint =>
      'صوّروا المشكلة. تُموَّه الوجوه ولوحات السيارات على الجهاز قبل الحفظ والإرسال.';

  @override
  String get retakePhoto => 'التقط مرة أخرى';

  @override
  String get processingPhoto => 'جارٍ تمويه الصورة وضغطها…';

  @override
  String get classifyingPhoto => 'الذكاء الاصطناعي يتعرّف على المشكلة…';

  @override
  String get aiUnsure => 'الذكاء الاصطناعي غير متأكد (؟). تحقّقوا من النوع.';

  @override
  String get aiManual => 'لم يتعرّف الذكاء الاصطناعي بثقة. اختاروا النوع.';

  @override
  String get aiNoIssue =>
      'لم يتم التعرّف على مشكلة في الصورة. التقطوا صورة أخرى أو اختاروا النوع.';

  @override
  String get aiUnavailable =>
      'التصنيف التلقائي غير متاح الآن. اختاروا النوع وسيُرسل البلاغ «بانتظار التصنيف».';

  @override
  String get severityOptional => 'الخطورة (اختياري)';

  @override
  String get severityLowest => '1 = عيب بسيط';

  @override
  String get severityHighest => '5 = خطر فوري';

  @override
  String get chooseType => 'اختاروا نوع المشكلة';

  @override
  String get locating => 'جارٍ تحديد الموقع…';

  @override
  String get locationFromMap => 'تم اختيار الموقع على الخريطة';

  @override
  String locationLowAccuracy(int meters) {
    return 'الموقع غير دقيق (±$meters م). يُفضَّل التحقق على الخريطة.';
  }

  @override
  String get locationOff =>
      'خدمات الموقع متوقفة. شغّلوها أو حدّدوا الموقع على الخريطة.';

  @override
  String get locationDenied => 'لا يوجد إذن للموقع. حدّدوا الموقع على الخريطة.';

  @override
  String get locationDeniedForever =>
      'إذن الموقع محظور. يمكن السماح به في الإعدادات أو تحديد الموقع على الخريطة.';

  @override
  String get locationUnavailable =>
      'تعذّر الحصول على الموقع. حاولوا مرة أخرى أو حدّدوا الموقع على الخريطة.';

  @override
  String get chooseOnMap => 'اختيار على الخريطة';

  @override
  String get openSettings => 'افتح الإعدادات';

  @override
  String get sending => 'جارٍ الإرسال…';

  @override
  String get reportSentTitle => 'تم إرسال البلاغ. شكرًا!';

  @override
  String get reportSavedOffline =>
      'تم حفظ البلاغ على الجهاز، وسيُرسل عند عودة الاتصال.';

  @override
  String get reportJoinedTitle => 'العطل قيد المعالجة بالفعل';

  @override
  String reportJoinedText(String status, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'أبلغ عنه $count ساكن.',
      many: 'أبلغ عنه $count ساكنًا.',
      few: 'أبلغ عنه $count سكان.',
      two: 'أبلغ عنه ساكنان.',
      one: 'أبلغ عنه ساكن واحد.',
    );
    return 'أضفنا بلاغك إلى عطل قائم. الحالة: $status. $_temp0';
  }

  @override
  String get reportRepeatedTitle => 'سبق أن أبلغت عن هذا العطل';

  @override
  String reportRepeatedText(String status, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'أبلغ عنه $count ساكن.',
      many: 'أبلغ عنه $count ساكنًا.',
      few: 'أبلغ عنه $count سكان.',
      two: 'أبلغ عنه ساكنان.',
      one: 'أبلغ عنه ساكن واحد.',
    );
    return 'حفظنا بلاغك الجديد أيضًا. الحالة: $status. $_temp0';
  }

  @override
  String get sendFailed => 'فشل الإرسال. حاولوا مرة أخرى.';

  @override
  String get photoOfReport => 'صورة البلاغ (مموّهة)';

  @override
  String get noReportsYet => 'لا توجد لديك بلاغات بعد.';

  @override
  String get reportsLoadError =>
      'تعذّر تحميل البلاغات. تحقّقوا من الاتصال وحاولوا مرة أخرى.';

  @override
  String get waitingToSend => 'بانتظار الإرسال';

  @override
  String routeTotals(int tasks, String km, String duration) {
    return '$tasks مهام · $km كم · $duration ساعات';
  }

  @override
  String get refreshRoute => 'تحديث المسار';

  @override
  String get routeFromDepot =>
      'لا يوجد موقع حالي داخل البلدة، لذلك يُحسب المسار من مستودع المجلس.';

  @override
  String get noOpenTasks => 'لا توجد مهام مفتوحة';

  @override
  String get mapLoadFailed => 'تعذّر تحميل الخريطة. القائمة أدناه محدَّثة.';

  @override
  String get routeStartLabel => 'نقطة الانطلاق';

  @override
  String navigationUnavailable(String coordinates) {
    return 'لم يُعثر على تطبيق ملاحة. الإحداثيات: $coordinates';
  }

  @override
  String get copyCoordinates => 'نسخ';

  @override
  String priorityTotal(int score) {
    return 'الأولوية $score:';
  }

  @override
  String priorityPoints(int points) {
    return '($points)';
  }

  @override
  String prioritySeverity(int severity) {
    return 'الخطورة $severity';
  }

  @override
  String priorityWaiting(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days يوم',
      many: '$days يومًا',
      few: '$days أيام',
      two: 'يومين',
      one: 'يومًا واحدًا',
    );
    return 'تنتظر $_temp0';
  }

  @override
  String priorityNearSchool(int meters) {
    return '$meters م من مدرسة';
  }

  @override
  String priorityNearKindergarten(int meters) {
    return '$meters م من روضة أطفال';
  }

  @override
  String priorityNearClinic(int meters) {
    return '$meters م من عيادة أو مستشفى';
  }

  @override
  String priorityNearWorship(int meters) {
    return '$meters م من مكان عبادة';
  }

  @override
  String get priorityRain => 'مطر غدًا';

  @override
  String get weatherDataCredit => 'بيانات الطقس: Open-Meteo.com';

  @override
  String get detailsAfterPhoto => 'تُملأ بعد التقاط الصورة.';

  @override
  String get locationTitle => 'الموقع';

  @override
  String get locationAfterPhoto => 'يُملأ بعد التقاط الصورة.';

  @override
  String get photoBlurBadge => 'تمويه الوجوه واللوحات على الجهاز';

  @override
  String dateToday(String time) {
    return 'اليوم، $time';
  }

  @override
  String dateYesterday(String time) {
    return 'أمس، $time';
  }

  @override
  String dateAndTime(String date, String time) {
    return '$date، $time';
  }

  @override
  String get descriptionRequired =>
      'عند اختيار \"أخرى\" يجب كتابة وصف قصير للعطل.';

  @override
  String get chooseFromGallery => 'اختيار من المعرض';

  @override
  String get addPhotoTitle => 'صور إضافية (اختياري)';

  @override
  String photosCount(int count, int max) {
    return '$count من $max صور';
  }

  @override
  String get mainPhotoHint => 'يفحص الذكاء الاصطناعي الصورة الرئيسية فقط.';

  @override
  String get takeAnotherPhoto => 'تصوير';

  @override
  String get galleryButton => 'المعرض';

  @override
  String get takeAnotherPhotoLabel => 'التقاط صورة إضافية';

  @override
  String get galleryButtonLabel => 'إضافة صورة من المعرض';

  @override
  String extraPhoto(int number) {
    return 'صورة $number';
  }

  @override
  String get makeMainPhoto => 'جعلها الرئيسية';

  @override
  String get removePhoto => 'إزالة الصورة';

  @override
  String get galleryFailed => 'تعذّر فتح المعرض. حاولوا مرة أخرى.';

  @override
  String get oldPhotoTitle => 'هل ما زالت المشكلة موجودة؟';

  @override
  String oldPhotoDate(String date) {
    return 'التُقطت الصورة بتاريخ $date.';
  }

  @override
  String get oldPhotoNoDate => 'لا يُعرف متى التُقطت الصورة.';

  @override
  String get oldPhotoYes => 'نعم، ما زالت موجودة';

  @override
  String get oldPhotoNo => 'لا';

  @override
  String get sendAnywayTitle =>
      'لم يجد الذكاء الاصطناعي مشكلة في الصورة. هل تريدون الإرسال على أي حال؟';

  @override
  String get sendAnywayText =>
      'إذا كانت هناك مشكلة فيمكنكم الإرسال. سيفحصها الطاقم.';

  @override
  String get sendAnyway => 'إرسال على أي حال';

  @override
  String get backToReport => 'العودة إلى البلاغ';

  @override
  String get locationFromPhoto => 'الموقع مأخوذ من الصورة';

  @override
  String get confirmPlaceNotice =>
      'اخترتم صورة من المعرض. قبل الإرسال، أكّدوا على الخريطة مكان المشكلة.';

  @override
  String get confirmPlaceButton => 'تأكيد المكان على الخريطة';

  @override
  String photoOf(int index, int total) {
    return 'صورة $index من $total';
  }

  @override
  String get previousPhoto => 'الصورة السابقة';

  @override
  String get nextPhoto => 'الصورة التالية';

  @override
  String get staffTitle => 'العاملون';

  @override
  String get staffEmpty => 'لا يوجد عاملون بعد. يمكنك إضافة الأول.';

  @override
  String get staffLoadError => 'تعذّر تحميل قائمة العاملين.';

  @override
  String get staffAdd => 'إضافة عامل';

  @override
  String get staffActive => 'فعّال';

  @override
  String get staffRemoved => 'تمت إزالته';

  @override
  String get staffRemove => 'إزالة العامل';

  @override
  String get staffRestore => 'إعادة العامل';

  @override
  String get staffWaiting => 'بانتظار تأكيد الخادم…';

  @override
  String staffRemoveTitle(String name) {
    return 'هل تريد إزالة $name؟';
  }

  @override
  String get staffRemoveText =>
      'سيُحظر الوصول فورًا، حتى بعد إعادة تعيين كلمة المرور. ما أُنجز يبقى محفوظًا، ويمكن إعادة الوصول في أي وقت.';

  @override
  String staffRemovedDone(String name) {
    return 'تم حظر وصول $name.';
  }

  @override
  String staffRestoredDone(String name) {
    return 'أُعيد وصول $name.';
  }

  @override
  String get staffCodeLabel => 'رمز العامل:';

  @override
  String staffAddedOn(String date) {
    return 'أُضيف في $date';
  }

  @override
  String get staffNameLabel => 'الاسم الكامل:';

  @override
  String get staffNameRequired => 'يجب إدخال الاسم الكامل';

  @override
  String get staffEmailOptional => 'البريد الإلكتروني (اختياري):';

  @override
  String get staffEmailRepeat => 'البريد الإلكتروني مرة أخرى:';

  @override
  String get staffEmailsDiffer => 'العنوانان غير متطابقين';

  @override
  String get staffNoEmailNote =>
      'بدون بريد إلكتروني لا يمكن استعادة كلمة مرور منسية، إلى أن يضيف العامل عنوانًا في المنطقة الشخصية.';

  @override
  String get staffNeedsConnection => 'إضافة عامل تحتاج إلى اتصال بالإنترنت.';

  @override
  String get staffCreate => 'إنشاء الحساب';

  @override
  String get staffTryAgain => 'محاولة أخرى';

  @override
  String staffCreatedTitle(String name) {
    return 'حساب $name جاهز';
  }

  @override
  String get staffPasswordOnce =>
      'تظهر كلمة المرور الآن فقط، ولا يمكن عرضها مرة أخرى. سلّمها للعامل قبل إغلاق الشاشة.';

  @override
  String get staffFirstPasswordLabel => 'كلمة المرور الأولى:';

  @override
  String get copy => 'نسخ';

  @override
  String get share => 'مشاركة';

  @override
  String get copied => 'تم النسخ';

  @override
  String staffShareText(String code, String password, String role) {
    return 'الدخول إلى CityLens AI\nرمز العامل: $code\nكلمة المرور الأولى: $password\nفي التطبيق اختر \"$role\"، وادخل بالرمز وكلمة المرور.';
  }

  @override
  String get done => 'إنهاء';

  @override
  String get staffCloseTitle => 'هل سُلّمت كلمة المرور للعامل؟';

  @override
  String get staffCloseText => 'بعد إغلاق الشاشة لا يمكن رؤيتها مرة أخرى.';

  @override
  String get staffCloseYes => 'نعم، إغلاق';

  @override
  String get staffErrorEmailInUse =>
      'هذا العنوان تابع لحساب آخر. ذلك الحساب لم يتغير. اختر عنوانًا آخر، أو تابع بدون بريد إلكتروني.';

  @override
  String get staffErrorNotCreated =>
      'لم يُنشأ الحساب، ولم يبقَ منه شيء. يمكن المحاولة مرة أخرى.';

  @override
  String get staffErrorUnfinished =>
      'انقطع الاتصال في المنتصف، ولا يُعرف إن اكتمل الحساب. حاول مرة أخرى للمتابعة من المكان نفسه.';

  @override
  String get staffErrorNotAllowed =>
      'لم تتم الموافقة على العملية. تأكد من أنك دخلت بحساب مدير.';

  @override
  String get staffErrorNetwork =>
      'لم يُجب الخادم، ولذلك لم يتأكد أي شيء. افحص الاتصال وحاول مرة أخرى.';

  @override
  String get staffLoginLabel => 'رمز العامل أو البريد الإلكتروني:';

  @override
  String get staffLoginRequired => 'يجب إدخال رمز العامل أو البريد الإلكتروني';

  @override
  String get staffLoginInvalid =>
      'هذا لا يشبه رمز عامل (8 خانات) أو بريدًا إلكترونيًا';

  @override
  String get staffLoginError =>
      'الرمز أو البريد الإلكتروني أو كلمة المرور غير صحيحة';

  @override
  String get staffResetBody =>
      'أدخل رمز العامل أو البريد الإلكتروني، وسنرسل رابطًا لإعادة تعيين كلمة المرور.';

  @override
  String get staffResetSent =>
      'إذا كان لهذا الحساب بريد إلكتروني، فقد أُرسل إليه رابط. إن لم يصل شيء، توجّه إلى المدير.';

  @override
  String get firstPasswordTitle => 'يُفضّل تغيير كلمة المرور';

  @override
  String get firstPasswordText =>
      'دخلت بكلمة المرور الأولى، التي رآها المدير أيضًا. كلمة مرور تعرفها وحدك تحمي الحساب أفضل.';

  @override
  String get firstPasswordChange => 'تغيير الآن';

  @override
  String get firstPasswordKeep => 'الاحتفاظ بكلمة المرور هذه';

  @override
  String get removedAccountTitle => 'الحساب غير فعّال';

  @override
  String get removedAccountText =>
      'أزال المدير وصول هذا الحساب. إن كان ذلك خطأً، توجّه إلى المدير.';

  @override
  String get noEmailYet => 'لا يوجد بريد إلكتروني في الحساب';

  @override
  String get changeEmailTitle => 'تغيير البريد الإلكتروني';

  @override
  String get addEmailTitle => 'إضافة بريد إلكتروني';

  @override
  String get changeEmailText =>
      'سنرسل رابطًا إلى العنوان الجديد، ولن يسري إلا بعد أن تفتحه. بعد ذلك قد تحتاج إلى الدخول من جديد. رمز العامل لا يتغير.';

  @override
  String get newEmailLabel => 'البريد الإلكتروني الجديد:';

  @override
  String get changeEmailButton => 'إرسال رابط';

  @override
  String changeEmailWaiting(String email) {
    return 'بانتظار التأكيد: $email. افتح الرابط الذي أُرسل إلى هذا العنوان.';
  }

  @override
  String get sameEmail => 'هذا هو عنوان الحساب الحالي';

  @override
  String nameHelperStaff(int max) {
    return 'حتى $max حرفًا. المدير يرى الاسم أيضًا';
  }

  @override
  String get driveSafety => 'السائق لا يلمس الهاتف أثناء القيادة.';

  @override
  String driveChecking(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count صور تنتظر فحص الذكاء الاصطناعي…',
      one: 'الذكاء الاصطناعي يفحص صورة واحدة…',
    );
    return '$_temp0';
  }

  @override
  String get driveFound => 'عُثر على مشكلة في الصورة الأخيرة.';

  @override
  String get driveNoIssue => 'لم يُعثر على مشكلة في الصورة الأخيرة. تم حذفها.';

  @override
  String driveNoAnswer(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'لم يُجب الذكاء الاصطناعي عن $count صور. هي في الانتظار.',
      one: 'لم يُجب الذكاء الاصطناعي عن صورة واحدة. هي في الانتظار.',
    );
    return '$_temp0';
  }

  @override
  String get drivePhotoNotUsed => 'لم تُحفظ الصورة الأخيرة. التقطها مرة أخرى.';

  @override
  String get driveMoving =>
      'المركبة تتحرك: الصور تُلتقط تلقائيًا. التصوير اليدوي ممكن فقط عند الوقوف.';

  @override
  String get driveNoSignal => 'لا يوجد موقع. بانتظار إشارة GPS…';

  @override
  String get driveLocationOff =>
      'خدمات الموقع مغلقة. لا يمكن التصوير بدون موقع.';

  @override
  String get driveLocationDenied =>
      'لا يوجد إذن للموقع. لا يمكن التصوير بدون موقع.';

  @override
  String get driveCameraOpening => 'يتم فتح الكاميرا…';

  @override
  String get driveWaitingForAi => 'صور كثيرة تنتظر الذكاء الاصطناعي.';

  @override
  String driveDailyLimit(int max) {
    return 'تم التقاط $max صورة اليوم على هذا الهاتف، وهذا هو الحد اليومي. يمكن المتابعة غدًا.';
  }

  @override
  String get driveAiQuota =>
      'انتهت الحصة المجانية للذكاء الاصطناعي حاليًا. توقف التصوير، والصور التي لم تُفحص في الانتظار.';

  @override
  String get checkAgain => 'فحص مرة أخرى';

  @override
  String get deleteWaitingPhotos => 'حذف الصور التي لم تُفحص';

  @override
  String get waitingPhotosDeleted => 'تم حذف الصور التي لم تُفحص';

  @override
  String get noFindings => 'لا توجد نتائج للمراجعة';

  @override
  String get noFindingsText =>
      'المشاكل التي يجدها الذكاء الاصطناعي في صور المركبة ستنتظر هنا.';

  @override
  String get findingUnsure =>
      'الذكاء الاصطناعي غير متأكد. افحص جيدًا قبل الموافقة.';

  @override
  String get findingAlreadyKnown =>
      'معروفة مسبقًا: توجد هنا مشكلة مفتوحة من النوع نفسه. ستُضاف الموافقة إليها.';

  @override
  String get findingNeedsPlace =>
      'الموقع ناقص أو غير دقيق. اختره على الخريطة قبل الموافقة.';

  @override
  String get findingOpenedIssue => 'تمت الموافقة وفُتحت مشكلة جديدة';

  @override
  String get findingJoinedIssue => 'تمت الموافقة وأُضيفت إلى مشكلة قائمة';

  @override
  String get findingRejected => 'رُفضت النتيجة وحُذفت الصورة';

  @override
  String get findingNotSaved =>
      'لم نتمكن من الحفظ. النتيجة ما زالت في الانتظار، حاول مرة أخرى.';

  @override
  String findingsWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count صور تنتظر المراجعة',
      one: 'صورة واحدة تنتظر المراجعة',
    );
    return '$_temp0';
  }

  @override
  String get drivePaused => 'متوقف مؤقتًا';

  @override
  String driveSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'حُذفت $count صور بدون فحص لأن الذكاء الاصطناعي لم يلحق.',
      one: 'حُذفت صورة واحدة بدون فحص لأن الذكاء الاصطناعي لم يلحق.',
    );
    return '$_temp0';
  }

  @override
  String get correctFinding => 'تصحيح النوع والخطورة';

  @override
  String get findingCorrected => 'تم التصحيح من قِبلك';

  @override
  String findingsKept(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other:
          'الصور التي لم تراجعها تُحفظ على هذا الهاتف فقط، بعد التمويه، وتُحذف بعد $days أيام.',
    );
    return '$_temp0';
  }

  @override
  String get findingsNotKept =>
      'تعذّر حفظ الصور على الهاتف. من الأفضل مراجعتها قبل إغلاق التطبيق.';

  @override
  String get logoutDeletesTitle => 'تسجيل الخروج وحذف الصور؟';

  @override
  String logoutDeletesMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'هناك صور من الجولة بانتظار المراجعة ($count). تسجيل الخروج سيحذفها من الهاتف ولا يمكن استعادتها.',
      one: 'صورة واحدة من الجولة ما زالت بانتظار المراجعة. تسجيل الخروج سيحذفها من الهاتف ولا يمكن استعادتها.',
    );
    return '$_temp0';
  }

  @override
  String get logoutAndDelete => 'خروج وحذف';

  @override
  String get reportFixedTooltip => 'لا يمكن التعديل: تم إصلاح المشكلة';

  @override
  String get reportTypeLocked =>
      'لا يمكن تغيير النوع، فقد تكون هناك بلاغات أخرى عن هذه المشكلة. يمكن تغيير الوصف.';

  @override
  String get changesNotSaved =>
      'لم يتم حفظ التغييرات. تحقق من الاتصال وحاول مرة أخرى.';

  @override
  String get villageMapTitle => 'خريطة القرية';

  @override
  String get noOpenIssues => 'لا توجد مشاكل مفتوحة في القرية';

  @override
  String openIssuesShown(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مشكلة مفتوحة',
      many: '$count مشكلة مفتوحة',
      few: '$count مشاكل مفتوحة',
      two: 'مشكلتان مفتوحتان',
      one: 'مشكلة مفتوحة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get seeItToo => 'أنا أيضًا أرى هذا';

  @override
  String get alreadyReported => 'سبق أن أبلغت';

  @override
  String get meTooLabel => 'أنا أيضًا';

  @override
  String get seenCounted =>
      'شكرًا! تم احتسابك، وأُضيفت المشكلة إلى \"بلاغاتي\".';

  @override
  String get seenClosed => 'تم إصلاح المشكلة بالفعل، لذلك لم يتم احتسابك.';

  @override
  String get seenNotConfirmed =>
      'لم نستلم تأكيدًا من الخادم. تحقق من الاتصال وحاول مرة أخرى.';

  @override
  String fixedDaysAgo(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'تم الإصلاح قبل $days يوم',
      many: 'تم الإصلاح قبل $days يومًا',
      few: 'تم الإصلاح قبل $days أيام',
      two: 'تم الإصلاح قبل يومين',
      one: 'تم الإصلاح أمس',
      zero: 'تم الإصلاح اليوم',
    );
    return '$_temp0';
  }

  @override
  String get beforeLabel => 'قبل';

  @override
  String get afterLabel => 'بعد';

  @override
  String get beforeAfterHint => 'حرّك المؤشر للمقارنة بين قبل وبعد';

  @override
  String beforeAfterValue(int percent) {
    return '$percent% من الصورة: قبل';
  }

  @override
  String get beforeAfterUnavailable =>
      'لا يمكن عرض صور قبل وبعد. قد لا يوجد اتصال، أو لا توجد صور للمقارنة.';

  @override
  String statusNewsOne(String type, String status) {
    return 'تحديث في بلاغك: $type. الحالة الآن: $status';
  }

  @override
  String statusNewsMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم تحديث $count من بلاغاتك',
      many: 'تم تحديث $count من بلاغاتك',
      few: 'تم تحديث $count من بلاغاتك',
      two: 'تم تحديث بلاغين من بلاغاتك',
    );
    return '$_temp0';
  }

  @override
  String statusNewsOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'عرض البلاغات',
      one: 'عرض البلاغ',
    );
    return '$_temp0';
  }

  @override
  String get coverageTitle => 'خريطة التغطية';

  @override
  String get coverageSubtitle => 'أي مناطق مُسحت أثناء القيادة، ومتى';

  @override
  String coverageRecent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count منطقة',
      few: '$count مناطق',
      two: 'منطقتان',
      one: 'منطقة واحدة',
      zero: 'لا مناطق',
    );
    return 'مُسحت خلال آخر 7 أيام: $_temp0';
  }

  @override
  String coverageAging(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count منطقة',
      few: '$count مناطق',
      two: 'منطقتان',
      one: 'منطقة واحدة',
      zero: 'لا مناطق',
    );
    return 'مُسحت قبل 8 إلى 14 يومًا: $_temp0';
  }

  @override
  String coverageOld(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count منطقة',
      few: '$count مناطق',
      two: 'منطقتان',
      one: 'منطقة واحدة',
      zero: 'لا مناطق',
    );
    return 'مُسحت قبل أكثر من 14 يومًا: $_temp0';
  }

  @override
  String get coverageNever => 'المنطقة بدون علامة لم تُمسح بعد.';

  @override
  String get coverageEmpty =>
      'لم تُمسح أي منطقة بعد. ستظهر المناطق هنا بعد جولة للطاقم في وضع القيادة.';

  @override
  String get coverageLoadError => 'تعذّر تحميل خريطة التغطية.';

  @override
  String get repairChecking => 'الذكاء الاصطناعي يفحص الإصلاح…';

  @override
  String get repairCheckingHint =>
      'حتى 10 ثوانٍ. بدون إجابة تُغلق المهمة كالمعتاد.';

  @override
  String get repairNotFixedTitle =>
      'بحسب الذكاء الاصطناعي، لم تُصلَح المشكلة بعد';

  @override
  String get repairUnsureTitle => 'الذكاء الاصطناعي غير متأكد من الإصلاح';

  @override
  String get repairWarningText =>
      'قد يخطئ الذكاء الاصطناعي، والقرار لك. يمكن العودة إلى المهمة، أو اختيار سبب وإغلاقها.';

  @override
  String get repairReasonNotVisible =>
      'الإصلاح لا يظهر في الصورة بسبب الزاوية أو الإضاءة';

  @override
  String get repairReasonTemporary => 'إصلاح مؤقت';

  @override
  String get repairReasonOriginal => 'الصورة الأصلية غير مناسبة';

  @override
  String get repairReasonOther => 'سبب آخر';

  @override
  String get repairBack => 'العودة إلى المهمة';

  @override
  String get repairCloseAnyway => 'إغلاق رغم ذلك';

  @override
  String get repairCheckTitle => 'فحص الإصلاح بالذكاء الاصطناعي';

  @override
  String get repairResultFixed => 'تم الإصلاح';

  @override
  String get repairResultNotFixed => 'لم يُصلَح';

  @override
  String get repairResultUnsure => 'غير متأكد';

  @override
  String get repairNotVerified =>
      'لم يتم التحقق. أُغلقت المهمة بدون إجابة من الذكاء الاصطناعي.';

  @override
  String repairConfidence(String result, int percent) {
    return '$result (الثقة $percent%)';
  }

  @override
  String repairClosedBecause(String reason) {
    return 'أُغلقت رغم ذلك. السبب: $reason';
  }

  @override
  String get repairNewPhotoUnchecked =>
      'هذه الإجابة عن صورة سابقة. الصورة الأخيرة لم تُفحص.';

  @override
  String get repairLoadError => 'تعذّر تحميل نتيجة الفحص.';

  @override
  String get problemAction => 'لا يمكن المعالجة الآن';

  @override
  String get problemTitle => 'لماذا لا يمكن المعالجة الآن؟';

  @override
  String get problemHint => 'ستخرج المهمة من المسار حتى يقرر المدير.';

  @override
  String get problemMissingMaterials => 'تنقص مواد';

  @override
  String get problemContractor => 'يلزم مقاول';

  @override
  String get problemSafety => 'خطر على السلامة';

  @override
  String get problemWrongPlace => 'الموقع خاطئ';

  @override
  String get problemNotFound => 'لم يُعثر على عطل';

  @override
  String get problemOther => 'سبب آخر';

  @override
  String get problemText => 'ما المشكلة؟';

  @override
  String get problemAddPhoto => 'إضافة صورة (اختياري)';

  @override
  String get problemPhoto => 'صورة المشكلة';

  @override
  String get problemSend => 'إرسال إلى المدير';

  @override
  String get problemSent => 'أُرسلت المشكلة إلى المدير';

  @override
  String get problemAlreadyReported =>
      'سبق الإبلاغ عن مشكلة في هذه المهمة، وهي بانتظار قرار المدير';

  @override
  String get problemWaiting => 'المهمة خارج المسار وبانتظار قرار المدير';

  @override
  String problemPostponedTo(String date) {
    return 'أُجّلت المهمة وستعود إلى المسار في $date';
  }

  @override
  String get problemByYou => 'أنت أبلغت';

  @override
  String get problemDecide => 'اتخاذ قرار';

  @override
  String get problemsLoadError => 'تعذّر تحميل المهام التي تنتظر قرارًا';

  @override
  String get sectionNeedsDecision => 'تحتاج إلى قرار';

  @override
  String get sectionNeedsDecisionHint =>
      'لم يتمكن الطاقم من معالجتها. هي خارج المسار حتى قرارك.';

  @override
  String get decisionRoute => 'إعادة إلى المسار الآن';

  @override
  String get decisionRouteDone => 'عادت المهمة إلى المسار';

  @override
  String get decisionPostpone => 'تأجيل إلى تاريخ';

  @override
  String get decisionPostponeTitle => 'متى تعود المهمة إلى المسار؟';

  @override
  String get decisionNoRepair => 'إغلاق بدون إصلاح';

  @override
  String get decisionNoRepairTitle => 'الإغلاق بدون إصلاح؟';

  @override
  String get decisionNoRepairText =>
      'سيُغلق العطل ولن يُحسب كإصلاح. سيرى السكان \"فُحص، لا حاجة إلى إصلاح\". لا يمكن التراجع عن الإغلاق.';

  @override
  String get decisionNoRepairConfirm => 'إغلاق';

  @override
  String get decisionNoRepairDone => 'أُغلق العطل بدون إصلاح';

  @override
  String get decisionNotConfirmed =>
      'لم يؤكد الخادم القرار. تحقق من الاتصال وحاول مرة أخرى';

  @override
  String get decisionChangedMeanwhile =>
      'تغيّر الوضع في هذه الأثناء ولم يُحفظ القرار. راجع القائمة';

  @override
  String get statusNoRepair => 'فُحص، لا حاجة إلى إصلاح';

  @override
  String get reportNoRepairTooltip => 'لا يمكن التعديل: فُحص العطل وأُغلق';

  @override
  String routeLeftOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مهمة خارج المسار بسبب مشاكل مُبلّغ عنها',
      few: '$count مهام خارج المسار بسبب مشاكل مُبلّغ عنها',
      two: 'مهمتان خارج المسار بسبب مشاكل مُبلّغ عنها',
      one: 'مهمة واحدة خارج المسار بسبب مشكلة مُبلّغ عنها',
    );
    return '$_temp0';
  }

  @override
  String get deleteAccountTitle => 'حذف الحساب';

  @override
  String get deleteAccountOpen => 'حذف حسابي';

  @override
  String get staffAccountClosedByManagement =>
      'حساب الطاقم أو المدير تغلقه الإدارة فقط. توجّه إلى مدير القسم.';

  @override
  String get deletedTitle => 'ما الذي يُحذف';

  @override
  String get deletedAccount =>
      'الحساب: البريد الإلكتروني والاسم وكلمة المرور وقائمة \"أنا أيضًا رأيت\"';

  @override
  String get deletedTexts => 'النص الذي كتبته في بلاغاتك';

  @override
  String get deletedPhone =>
      'ما حفظه التطبيق عنك على هذا الهاتف، بما في ذلك البلاغات التي لم تُرسل بعد';

  @override
  String get keptTitle => 'ما الذي يبقى';

  @override
  String get keptIssues =>
      'الأعطال التي أبلغت عنها، مع الموقع والنوع والصور المموّهة';

  @override
  String get keptCount => 'عدد المبلّغين عن كل عطل';

  @override
  String get keptWhy =>
      'تحتاجها القرية من أجل التصليح. لا يظهر فيها اسمك ولا بريدك الإلكتروني.';

  @override
  String deleteUnsentWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'هناك بلاغات لم تُرسل بعد ($count). إذا حذفت الحساب الآن فقد تُحذف. لإرسالها، ارجع وانتظر الاتصال.',
      one: 'هناك بلاغ واحد لم يُرسل بعد. إذا حذفت الحساب الآن فقد يُحذف. لإرساله، ارجع وانتظر الاتصال.',
    );
    return '$_temp0';
  }

  @override
  String get confirmIdentityTitle => 'التحقق قبل الحذف';

  @override
  String get confirmWithGoogle =>
      'للمتابعة، اختر مرة أخرى حساب Google المرتبط.';

  @override
  String get deleteAccountButton => 'متابعة إلى الحذف';

  @override
  String get deleteAccountConfirmTitle => 'حذف الحساب نهائيًا؟';

  @override
  String get deleteAccountConfirmBody =>
      'لا يمكن التراجع عن الحذف أو استعادة الحساب.';

  @override
  String get deleteAccountConfirm => 'حذف نهائي';

  @override
  String get accountDeleted => 'تم حذف الحساب';

  @override
  String get deletionUnfinished =>
      'بدأ الحذف ولم يكتمل. تحقق من الاتصال واحذف مرة أخرى.';

  @override
  String get identityExpired => 'مرّ وقت طويل. تحقق من هويتك مرة أخرى وتابع.';

  @override
  String get shiftStartTitle => 'بدء الوردية';

  @override
  String get startShift => 'ابدأ الوردية';

  @override
  String get endShift => 'إنهاء الوردية';

  @override
  String get endShiftTitle => 'إنهاء الوردية؟';

  @override
  String get endShiftMessage =>
      'ستبقى المهام المفتوحة في المسار. ستُحذف علامات ما أُخذ.';

  @override
  String get shiftOnlyOnPhone =>
      'تُحفظ الوردية على هذا الهاتف فقط، وليست سجلًا لساعات العمل.';

  @override
  String get shiftTasks => 'مهام';

  @override
  String get shiftUrgent => 'عاجلة';

  @override
  String get shiftKm => 'كم (تقديري)';

  @override
  String get shiftHours => 'ساعات (تقديري)';

  @override
  String get routeMayBeOld =>
      'لا يوجد اتصال. هذا آخر مسار تم تحميله، وقد لا يكون محدّثًا.';

  @override
  String get noSavedTasks => 'لا يوجد اتصال، ولا توجد مهام محفوظة على الهاتف.';

  @override
  String get materialsTitle => 'ماذا نأخذ';

  @override
  String get materialsEstimate =>
      'الكميات تقديرية. ضعوا علامة على ما أُخذ. أدوات العمل، مثل السلّم، ليست في القائمة.';

  @override
  String materialForTasks(String type, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'لـ $count مهمة',
      few: 'لـ $count مهام',
      two: 'لمهمتين',
      one: 'لمهمة واحدة',
    );
    return '$_temp0: $type';
  }

  @override
  String materialsOther(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'لا توجد قائمة مواد لـ $count مهمة من نوع \"أخرى\". راجعوا تفاصيل المهام.',
      few:
          'لا توجد قائمة مواد لـ $count مهام من نوع \"أخرى\". راجعوا تفاصيل المهام.',
      two:
          'لا توجد قائمة مواد لمهمتين من نوع \"أخرى\". راجعوا تفاصيل المهمتين.',
      one: 'لا توجد قائمة مواد لمهمة واحدة من نوع \"أخرى\". راجعوا تفاصيل المهمة.',
    );
    return '$_temp0';
  }

  @override
  String unitBag25kg(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count كيسًا 25 كغم',
      few: '$count أكياس 25 كغم',
      two: 'كيسان 25 كغم',
      one: 'كيس واحد 25 كغم',
    );
    return '$_temp0';
  }

  @override
  String unitLitre(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count لترًا',
      few: '$count لترات',
      two: 'لتران',
      one: 'لتر واحد',
    );
    return '$_temp0';
  }

  @override
  String unitPiece(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count قطعة',
      few: '$count قطع',
      two: 'قطعتان',
      one: 'قطعة واحدة',
    );
    return '$_temp0';
  }

  @override
  String unitPair(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count زوجًا',
      few: '$count أزواج',
      two: 'زوجان',
      one: 'زوج واحد',
    );
    return '$_temp0';
  }

  @override
  String get materialColdAsphalt => 'إسفلت بارد';

  @override
  String get materialBitumenPrimer => 'برايمر بيتوميني';

  @override
  String get materialStreetBulb => 'لمبة لعمود إنارة';

  @override
  String get materialLampFuse => 'فيوز لعمود إنارة';

  @override
  String get materialWasteBags => 'أكياس نفايات متينة';

  @override
  String get materialDisposableGloves => 'قفازات تُستعمل مرة واحدة';

  @override
  String get materialPavingStones => 'حجارة رصف';

  @override
  String get materialBeddingSand => 'رمل للفرشة';

  @override
  String get materialConcreteMix => 'خلطة خرسانة جافة';

  @override
  String get metricsNowTitle => 'الآن';

  @override
  String get metricsPeriodTitle => 'لفترة محددة';

  @override
  String get periodLast7Days => 'آخر 7 أيام';

  @override
  String get periodLast30Days => 'آخر 30 يومًا';

  @override
  String get periodThisMonth => 'هذا الشهر';

  @override
  String get periodOwnDates => 'اختيار تواريخ';

  @override
  String get periodFrom => 'من تاريخ';

  @override
  String get periodTo => 'حتى تاريخ';

  @override
  String periodDates(String first, String last) {
    return '$first حتى $last';
  }

  @override
  String get periodNoData => 'لا توجد بيانات لهذه الفترة';

  @override
  String get periodOpened => 'فُتحت';

  @override
  String get periodFixed => 'أُصلحت';

  @override
  String get periodNoRepair => 'أُغلقت دون إصلاح';

  @override
  String get periodNoRepairNote => 'لم تُحسب ضمن ما أُصلح';

  @override
  String get periodResponse => 'متوسط زمن الاستجابة';

  @override
  String get periodResponseDays => 'متوسط زمن الاستجابة (أيام)';

  @override
  String get periodResponseHours => 'متوسط زمن الاستجابة (ساعات)';

  @override
  String periodLessThan(String value) {
    return 'أقل من $value';
  }

  @override
  String get periodNothingFixed => 'لم يُصلَح أي عطل في هذه الفترة';

  @override
  String get periodNotMeasured => 'وقت الإغلاق غير معروف بعد';

  @override
  String periodMeasured(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'من الفتح حتى الإصلاح، حسب $count عطل',
      many: 'من الفتح حتى الإصلاح، حسب $count عطلًا',
      few: 'من الفتح حتى الإصلاح، حسب $count أعطال',
      two: 'من الفتح حتى الإصلاح، حسب عطلين',
      one: 'من الفتح حتى الإصلاح، حسب عطل واحد',
    );
    return '$_temp0';
  }
}
