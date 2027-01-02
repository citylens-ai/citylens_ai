// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'CityLens AI';

  @override
  String get languageNameNative => 'English';

  @override
  String get demoNoBackend => 'Demo only – no server yet';

  @override
  String get appLogoLabel => 'CityLens AI logo';

  @override
  String get loginTagline => 'A smart eye for village maintenance';

  @override
  String get aiSuggestion => 'AI suggestion';

  @override
  String get aiDetection => 'AI detection';

  @override
  String get emailLabel => 'Email:';

  @override
  String get emailHint => 'name@example.com';

  @override
  String get passwordLabel => 'Password:';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get rememberMe => 'Remember me';

  @override
  String signedOutInactive(int days) {
    return 'You have not used the app for $days days, so please log in again.';
  }

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get createAccount => 'No account? Sign up';

  @override
  String get emailRequired => 'Enter your email';

  @override
  String get emailInvalid => 'This email address is not valid';

  @override
  String get passwordRequired => 'Enter your password';

  @override
  String passwordTooShort(int min) {
    return 'The password needs at least $min characters';
  }

  @override
  String passwordHelper(int min) {
    return 'At least $min characters';
  }

  @override
  String get passwordsDoNotMatch => 'The passwords do not match';

  @override
  String get authErrorInvalidCredentials => 'Wrong email or password';

  @override
  String get authErrorEmailInUse => 'An account with this email already exists';

  @override
  String get authErrorWeakPassword => 'This password is too weak';

  @override
  String get authErrorTooManyRequests =>
      'Too many attempts. Try again in a few minutes';

  @override
  String get authErrorNetwork =>
      'No internet connection. Check it and try again';

  @override
  String get authErrorUnknown => 'Something went wrong. Try again';

  @override
  String get signUpTitle => 'Create account';

  @override
  String get signUpIntro =>
      'New accounts start as residents. Crew and managers get access from the council.';

  @override
  String get confirmPasswordLabel => 'Confirm password:';

  @override
  String get signUpButton => 'Create account';

  @override
  String get haveAccount => 'Already have an account? Log in';

  @override
  String get resetPasswordTitle => 'Reset password';

  @override
  String get resetPasswordBody =>
      'We will send a password reset link to your email.';

  @override
  String get sendResetLink => 'Send link';

  @override
  String get resetLinkSent =>
      'If an account uses this email, a reset link is on its way';

  @override
  String get login => 'Log in';

  @override
  String get loginHomeHint => 'The home screen depends on the account role';

  @override
  String get roleResident => 'Resident';

  @override
  String get roleCrew => 'Crew';

  @override
  String get roleManager => 'Manager';

  @override
  String get chooseRole => 'Who is using the app?';

  @override
  String get roleResidentAbout => 'Report hazards and follow the repair';

  @override
  String get roleCrewAbout => 'Today\'s route, navigation and closing tasks';

  @override
  String get roleManagerAbout => 'Ops room, metrics and priorities';

  @override
  String get staffAccountsNote =>
      'Crew and manager accounts are opened by the management.';

  @override
  String get or => 'or';

  @override
  String get continueWithGoogle => 'Continue with Google';

  @override
  String get googlePasswordHint =>
      'Already have a password? Log in with it first, then connect Google in the personal area.';

  @override
  String get googleCancelled => 'The Google sign-in was not completed';

  @override
  String get googleUnavailable =>
      'Google cannot be used on this device. You can log in with email and password';

  @override
  String get accountDisabled =>
      'This account is disabled. Contact the management';

  @override
  String get accountHasPassword =>
      'This email has an account with a password. Log in with it, then connect Google in the personal area';

  @override
  String signedInAs(String role) {
    String _temp0 = intl.Intl.selectLogic(role, {
      'crew': 'You are in a crew account',
      'manager': 'You are in a manager account',
      'other': 'You are in a resident account',
    });
    return '$_temp0';
  }

  @override
  String get menuLanguage => 'Language';

  @override
  String get appearanceTitle => 'Appearance';

  @override
  String get appearanceLight => 'Light';

  @override
  String get appearanceDark => 'Dark';

  @override
  String get appearanceSystem => 'Follow the phone';

  @override
  String get switchToLight => 'Switch to light mode';

  @override
  String get switchToDark => 'Switch to dark mode';

  @override
  String get logout => 'Log out';

  @override
  String get profileTitle => 'Personal area';

  @override
  String get profileDetailsTitle => 'My details';

  @override
  String get roleLabel => 'Role:';

  @override
  String get nameLabel => 'Name:';

  @override
  String nameHelper(int max) {
    return 'Up to $max characters. Only you see the name';
  }

  @override
  String nameTooLong(int max) {
    return 'The name is too long: up to $max characters';
  }

  @override
  String get saveName => 'Save name';

  @override
  String get nameSaved => 'The name was saved';

  @override
  String get nameRemoved => 'The name was removed';

  @override
  String get namePending =>
      'No answer from the server. The name will be saved when there is a connection';

  @override
  String get changePasswordTitle => 'Change password';

  @override
  String get currentPasswordLabel => 'Current password:';

  @override
  String get newPasswordLabel => 'New password:';

  @override
  String get repeatNewPasswordLabel => 'Repeat the new password:';

  @override
  String get changePasswordButton => 'Change password';

  @override
  String get passwordChanged => 'The password was changed';

  @override
  String get changePasswordNote =>
      'Other devices will need to log in again with the new password.';

  @override
  String get authErrorWrongCurrentPassword => 'The current password is wrong';

  @override
  String get verifyEmailTitle => 'Email verification';

  @override
  String get verifyEmailBody =>
      'Verifying the address protects your password. The app also works without it.';

  @override
  String get verifyEmailButton => 'Send verification link';

  @override
  String verifyEmailWait(int seconds) {
    return 'You can send again in $seconds seconds';
  }

  @override
  String get verifyEmailSent =>
      'An email with a link was sent. Open the link and come back to the app. Not there? Check the spam folder.';

  @override
  String get emailVerified => 'The email is verified';

  @override
  String get connectGoogle => 'Connect Google';

  @override
  String get connectGoogleBody =>
      'After connecting you can also sign in with Google. The password keeps working.';

  @override
  String get googleConnected =>
      'Google is connected. You can sign in with it or with the password';

  @override
  String get googleInUse =>
      'This Google account already belongs to another account';

  @override
  String get googleOtherAccount =>
      'Another Google account was picked. Pick the one connected here';

  @override
  String get addPasswordTitle => 'Add a password';

  @override
  String get addPasswordBody =>
      'Your account has no password, and you sign in with Google. You can add a password, and Google keeps working. You need to pick the Google account again.';

  @override
  String get addPasswordButton => 'Pick Google account and add';

  @override
  String get passwordAdded => 'The password was added';

  @override
  String get typePothole => 'Pothole';

  @override
  String get typeBrokenLight => 'Broken streetlight';

  @override
  String get typeWaste => 'Waste';

  @override
  String get typeBrokenSidewalk => 'Broken sidewalk';

  @override
  String get typeOther => 'Other';

  @override
  String get statusReceived => 'Received';

  @override
  String get statusPlanned => 'Planned';

  @override
  String get statusFixed => 'Fixed';

  @override
  String get typeLabel => 'Type';

  @override
  String get severityLabel => 'Severity';

  @override
  String get statusLabel => 'Status';

  @override
  String severityValue(int level) {
    return 'Severity $level';
  }

  @override
  String reportersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reporters',
      one: '1 reporter',
    );
    return '$_temp0';
  }

  @override
  String get map => 'Map';

  @override
  String get dailyRouteTitle => 'Today\'s route';

  @override
  String routeSummary(int tasks, int km, String duration) {
    return '$tasks tasks · $km km · $duration hours';
  }

  @override
  String get startDrive => 'Start drive';

  @override
  String get driveModeTitle => 'Drive mode';

  @override
  String get driveActive => 'Active';

  @override
  String captureEvery(int meters) {
    return 'Taking a photo every $meters m';
  }

  @override
  String driveCounters(int captured, int detected) {
    return 'Captured: $captured · Detected: $detected';
  }

  @override
  String get captureNow => 'Capture\nnow';

  @override
  String get endDrive => 'End drive';

  @override
  String get endDriveTitle => 'End the drive?';

  @override
  String get endDriveMessage =>
      'Automatic photos will stop. Then you review the findings, and approve or reject each one.';

  @override
  String get detectionsReviewTitle => 'Detected issues';

  @override
  String detectionCounter(int current, int total) {
    return '$current of $total';
  }

  @override
  String get approve => 'Approve';

  @override
  String get reject => 'Reject';

  @override
  String get nextDetection => 'Next detection';

  @override
  String get finishAndReturn => 'Finish and return to route';

  @override
  String get taskDetailsTitle => 'Task details';

  @override
  String get issuePhotos => 'Issue photos';

  @override
  String openedDaysAgo(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Opened $days days ago',
      one: 'Opened 1 day ago',
      zero: 'Opened today',
    );
    return '$_temp0';
  }

  @override
  String get navigateToTask => 'Navigate to task';

  @override
  String get takeAfterPhoto => 'Take \"after\" photo';

  @override
  String get closingTitle => 'Closing the task';

  @override
  String get closeTask => 'Close task';

  @override
  String get taskNotFound => 'Task not found. It may have been deleted.';

  @override
  String get taskLoadError =>
      'Can\'t load the task. Check the connection and try again.';

  @override
  String openedOn(String date) {
    return 'Opened on $date';
  }

  @override
  String fromResidents(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'From the residents',
      one: 'From the resident',
    );
    return '$_temp0';
  }

  @override
  String get originalPhoto => 'Original photo';

  @override
  String get noOriginalPhoto => 'This issue has no original photo';

  @override
  String get originalPhotoLoadError => 'Can\'t load the photo';

  @override
  String get afterPhoto => '\"After\" photo';

  @override
  String get retakeAfterPhoto => 'Retake';

  @override
  String get closeNeedsAfterPhoto => 'To close, take an \"after\" photo first';

  @override
  String get taskClosedSent => 'Task closed';

  @override
  String get taskClosedPending =>
      'Task closed. Waiting to send: it will be sent when the connection is back';

  @override
  String get closeFailed => 'Can\'t close the task. Try again';

  @override
  String get taskAlreadyClosed => 'Task closed';

  @override
  String closedOn(String date) {
    return 'Closed on $date';
  }

  @override
  String get afterPhotoCameraTitle => '\"After\" photo';

  @override
  String get capturePhoto => 'Take photo';

  @override
  String get hideGhostPhoto => 'Hide photo';

  @override
  String get showGhostPhoto => 'Show photo';

  @override
  String get noGhostPhoto => 'No original photo to compare';

  @override
  String get cameraPermissionDenied =>
      'No camera permission. You can allow it in the phone settings.';

  @override
  String get cameraFailed => 'Can\'t open the camera';

  @override
  String get tryAgain => 'Try again';

  @override
  String get photoProcessingFailed =>
      'The photo could not be processed. Take it again';

  @override
  String get taskClosed => 'Task closed (demo)';

  @override
  String get cantHandleNow => 'Can\'t handle now';

  @override
  String get newReportTitle => 'New report';

  @override
  String get cameraPreview => 'Camera preview\nthen the captured photo';

  @override
  String get descriptionLabel => 'Description';

  @override
  String get editDescription => 'Edit description';

  @override
  String get locationDetected => 'Location detected';

  @override
  String get changeLocation => 'Change';

  @override
  String get pickLocationTitle => 'Choose the location';

  @override
  String get pickLocationHint =>
      'Move the map so the pin is exactly on the issue';

  @override
  String get confirmLocation => 'Confirm location';

  @override
  String get pickLocationMapLabel =>
      'Map for choosing the location. The pin in the middle marks the issue.';

  @override
  String get zoomIn => 'Zoom in';

  @override
  String get zoomOut => 'Zoom out';

  @override
  String get reportDetailsTitle => 'Issue details';

  @override
  String get sendReport => 'Send report';

  @override
  String get reportSent => 'Report sent (demo)';

  @override
  String get myReportsTitle => 'My reports';

  @override
  String get reportActionsTooltip => 'Report actions';

  @override
  String get editAction => 'Edit';

  @override
  String get deleteAction => 'Delete';

  @override
  String get deleteReportTitle => 'Delete this report?';

  @override
  String get deleteReportMessage =>
      'The report will be removed from your list.';

  @override
  String get cancel => 'Cancel';

  @override
  String get undo => 'Undo';

  @override
  String get reportDeleted => 'Report deleted';

  @override
  String get changesSaved => 'Changes saved';

  @override
  String get reportLockedTooltip =>
      'Can\'t be changed: the crew is already working on it';

  @override
  String get editReportTitle => 'Edit report';

  @override
  String get saveChanges => 'Save changes';

  @override
  String get fixedFieldsHint =>
      'The photo and location can\'t be changed. If they are wrong, send a new report.';

  @override
  String get dashboardTitle => 'Ops room';

  @override
  String get metricOpen => 'Open';

  @override
  String get tabLiveMap => 'Live map';

  @override
  String get tabStatus => 'Status and tasks';

  @override
  String get tabMetrics => 'Metrics';

  @override
  String get issuesLoadError => 'Can\'t load the issues. Check the connection.';

  @override
  String filterChipLabel(String label, String value) {
    return '$label: $value';
  }

  @override
  String get filterAll => 'All';

  @override
  String severityAtLeast(int level) {
    return '$level and up';
  }

  @override
  String get statusOpen => 'Open';

  @override
  String get noIssuesYet => 'No issues yet';

  @override
  String get noMatchingIssues => 'No matching issues';

  @override
  String get clearFilter => 'Clear filter';

  @override
  String issuesShown(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count issues',
      one: '1 issue',
    );
    return '$_temp0';
  }

  @override
  String get urgentBadge => 'Urgent';

  @override
  String get markUrgentAction => 'Mark as urgent';

  @override
  String get cancelUrgentAction => 'Cancel urgent';

  @override
  String get markedUrgent => 'Marked as urgent';

  @override
  String get urgentCancelled => 'Urgent cancelled';

  @override
  String get urgentFailed => 'Can\'t update. Try again';

  @override
  String get sectionPlanned => 'Planned';

  @override
  String get sectionPlannedHint =>
      'The manager approved them for work. This is not a date: the daily route sets the order of work.';

  @override
  String get sectionReceived => 'Received, not planned yet';

  @override
  String get sectionReceivedHint =>
      'Issues that are not planned yet can also be in the daily route.';

  @override
  String get noPlanned => 'No planned issues';

  @override
  String get noRecentlyFixed => 'No issues were fixed in the last 7 days';

  @override
  String get noReceived => 'No issues are waiting to be planned';

  @override
  String get markPlannedAction => 'Mark as planned';

  @override
  String get unplanAction => 'Move back to \"Received\"';

  @override
  String get markedPlanned => 'Marked as planned';

  @override
  String get unplanned => 'The issue is back to \"Received\"';

  @override
  String get updateWaiting =>
      'The change is saved on the phone and will be sent when the connection returns';

  @override
  String get issueClosedMeanwhile =>
      'The issue is already closed, so the change was not saved';

  @override
  String get trendTitle => 'Opened and fixed in the last 7 days';

  @override
  String trendOpened(int count) {
    return 'Opened: $count';
  }

  @override
  String trendFixed(int count) {
    return 'Fixed: $count';
  }

  @override
  String trendDay(String day, int opened, int fixed) {
    return '$day: $opened opened, $fixed fixed';
  }

  @override
  String get metricUrgent => 'Urgent';

  @override
  String get metricFixed7Days => 'Fixed in the last 7 days';

  @override
  String get metricAvgWaiting => 'Average waiting days';

  @override
  String get openByTypeTitle => 'Open issues by type';

  @override
  String get takePhoto => 'Take photo';

  @override
  String get takePhotoHint =>
      'Photograph the issue. Faces and license plates are blurred on the device before saving and sending.';

  @override
  String get retakePhoto => 'Retake photo';

  @override
  String get processingPhoto => 'Blurring and compressing the photo…';

  @override
  String get classifyingPhoto => 'AI is identifying the issue…';

  @override
  String get aiUnsure => 'AI is not sure (?). Check the type.';

  @override
  String get aiManual =>
      'AI could not identify it with confidence. Choose the type.';

  @override
  String get aiNoIssue =>
      'No issue found in the photo. Retake it or choose the type.';

  @override
  String get aiUnavailable =>
      'Automatic classification is not available now. Choose the type; the report is sent as \"Awaiting classification\".';

  @override
  String get severityOptional => 'Severity (optional)';

  @override
  String get severityLowest => '1 = Minor flaw';

  @override
  String get severityHighest => '5 = Immediate danger';

  @override
  String get chooseType => 'Choose the issue type';

  @override
  String get locating => 'Finding your location…';

  @override
  String get locationFromMap => 'Location chosen on the map';

  @override
  String locationLowAccuracy(int meters) {
    return 'The location is not accurate (±$meters m). Check it on the map.';
  }

  @override
  String get locationOff =>
      'Location services are off. Turn them on or mark the location on the map.';

  @override
  String get locationDenied =>
      'No location permission. Mark the location on the map.';

  @override
  String get locationDeniedForever =>
      'Location permission is blocked. Allow it in Settings, or mark the location on the map.';

  @override
  String get locationUnavailable =>
      'Could not get your location. Try again or mark it on the map.';

  @override
  String get chooseOnMap => 'Choose on map';

  @override
  String get openSettings => 'Open settings';

  @override
  String get sending => 'Sending…';

  @override
  String get reportSentTitle => 'Report sent. Thank you!';

  @override
  String get reportSavedOffline =>
      'The report is saved on the device and will be sent when the connection returns.';

  @override
  String get reportJoinedTitle => 'This issue is already being handled';

  @override
  String reportJoinedText(String status, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count residents reported it.',
      one: '1 resident reported it.',
    );
    return 'We added your report to an existing issue. Status: $status. $_temp0';
  }

  @override
  String get reportRepeatedTitle => 'You already reported this issue';

  @override
  String reportRepeatedText(String status, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count residents reported it.',
      one: '1 resident reported it.',
    );
    return 'We saved your new report too. Status: $status. $_temp0';
  }

  @override
  String get sendFailed => 'Sending failed. Try again.';

  @override
  String get photoOfReport => 'Report photo (blurred)';

  @override
  String get noReportsYet => 'You have no reports yet.';

  @override
  String get reportsLoadError =>
      'Could not load your reports. Check the connection and try again.';

  @override
  String get waitingToSend => 'Waiting to send';

  @override
  String routeTotals(int tasks, String km, String duration) {
    return '$tasks tasks · $km km · $duration hours';
  }

  @override
  String get refreshRoute => 'Refresh route';

  @override
  String get routeFromDepot =>
      'No current location in the village, so the route starts at the council depot.';

  @override
  String get noOpenTasks => 'No open tasks';

  @override
  String get mapLoadFailed =>
      'The map did not load. The list below is up to date.';

  @override
  String get routeStartLabel => 'Starting point';

  @override
  String navigationUnavailable(String coordinates) {
    return 'No navigation app found. Coordinates: $coordinates';
  }

  @override
  String get copyCoordinates => 'Copy';

  @override
  String priorityTotal(int score) {
    return 'Priority $score:';
  }

  @override
  String priorityPoints(int points) {
    return '($points)';
  }

  @override
  String prioritySeverity(int severity) {
    return 'Severity $severity';
  }

  @override
  String priorityWaiting(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return 'waiting $_temp0';
  }

  @override
  String priorityNearSchool(int meters) {
    return '$meters m from a school';
  }

  @override
  String priorityNearKindergarten(int meters) {
    return '$meters m from a kindergarten';
  }

  @override
  String priorityNearClinic(int meters) {
    return '$meters m from a clinic or hospital';
  }

  @override
  String priorityNearWorship(int meters) {
    return '$meters m from a place of worship';
  }

  @override
  String get priorityRain => 'rain tomorrow';

  @override
  String get weatherDataCredit => 'Weather data by Open-Meteo.com';

  @override
  String get detailsAfterPhoto => 'Filled in after the photo.';

  @override
  String get locationTitle => 'Location';

  @override
  String get locationAfterPhoto => 'Filled in after the photo.';

  @override
  String get photoBlurBadge => 'Face and plate blurring on the device';

  @override
  String dateToday(String time) {
    return 'Today, $time';
  }

  @override
  String dateYesterday(String time) {
    return 'Yesterday, $time';
  }

  @override
  String dateAndTime(String date, String time) {
    return '$date, $time';
  }

  @override
  String get descriptionRequired =>
      'For \"Other\", write a short description of the issue.';

  @override
  String get chooseFromGallery => 'Choose from gallery';

  @override
  String get addPhotoTitle => 'More photos (optional)';

  @override
  String photosCount(int count, int max) {
    return '$count of $max photos';
  }

  @override
  String get mainPhotoHint => 'The AI checks only the main photo.';

  @override
  String get takeAnotherPhoto => 'Camera';

  @override
  String get galleryButton => 'Gallery';

  @override
  String get takeAnotherPhotoLabel => 'Take another photo';

  @override
  String get galleryButtonLabel => 'Add a photo from the gallery';

  @override
  String extraPhoto(int number) {
    return 'Photo $number';
  }

  @override
  String get makeMainPhoto => 'Make main';

  @override
  String get removePhoto => 'Remove photo';

  @override
  String get galleryFailed => 'Could not open the gallery. Please try again.';

  @override
  String get oldPhotoTitle => 'Is the problem still there?';

  @override
  String oldPhotoDate(String date) {
    return 'The photo was taken on $date.';
  }

  @override
  String get oldPhotoNoDate => 'We do not know when the photo was taken.';

  @override
  String get oldPhotoYes => 'Yes, still there';

  @override
  String get oldPhotoNo => 'No';

  @override
  String get sendAnywayTitle =>
      'The AI found no issue in the photo. Send anyway?';

  @override
  String get sendAnywayText =>
      'If there is a problem, you can send it. The crew will check.';

  @override
  String get sendAnyway => 'Send anyway';

  @override
  String get backToReport => 'Back to the report';

  @override
  String get locationFromPhoto => 'The place comes from the photo';

  @override
  String get confirmPlaceNotice =>
      'You chose a photo from the gallery. Before sending, confirm on the map where the problem is.';

  @override
  String get confirmPlaceButton => 'Confirm the place on the map';

  @override
  String photoOf(int index, int total) {
    return 'Photo $index of $total';
  }

  @override
  String get previousPhoto => 'Previous photo';

  @override
  String get nextPhoto => 'Next photo';

  @override
  String get staffTitle => 'Workers';

  @override
  String get staffEmpty => 'No workers yet. You can add the first one.';

  @override
  String get staffLoadError => 'We could not load the workers.';

  @override
  String get staffAdd => 'Add a worker';

  @override
  String get staffActive => 'Active';

  @override
  String get staffRemoved => 'Removed';

  @override
  String get staffRemove => 'Remove worker';

  @override
  String get staffRestore => 'Restore worker';

  @override
  String get staffWaiting => 'Waiting for the server…';

  @override
  String staffRemoveTitle(String name) {
    return 'Remove $name?';
  }

  @override
  String get staffRemoveText =>
      'Access stops at once, also after a password reset. Finished work is kept, and you can restore access at any time.';

  @override
  String staffRemovedDone(String name) {
    return 'Access of $name is off.';
  }

  @override
  String staffRestoredDone(String name) {
    return 'Access of $name is on again.';
  }

  @override
  String get staffCodeLabel => 'Worker code:';

  @override
  String staffAddedOn(String date) {
    return 'Added on $date';
  }

  @override
  String get staffNameLabel => 'Full name:';

  @override
  String get staffNameRequired => 'Enter the full name';

  @override
  String get staffEmailOptional => 'Email (optional):';

  @override
  String get staffEmailRepeat => 'Email again:';

  @override
  String get staffEmailsDiffer => 'The two addresses are not the same';

  @override
  String get staffNoEmailNote =>
      'Without an email, a forgotten password cannot be recovered until the worker adds an address in the personal area.';

  @override
  String get staffNeedsConnection =>
      'Adding a worker needs an internet connection.';

  @override
  String get staffCreate => 'Create the account';

  @override
  String get staffTryAgain => 'Try again';

  @override
  String staffCreatedTitle(String name) {
    return 'The account of $name is ready';
  }

  @override
  String get staffPasswordOnce =>
      'The password is shown only now and cannot be shown again. Give it to the worker before you close this screen.';

  @override
  String get staffFirstPasswordLabel => 'First password:';

  @override
  String get copy => 'Copy';

  @override
  String get share => 'Share';

  @override
  String get copied => 'Copied';

  @override
  String staffShareText(String code, String password, String role) {
    return 'Sign in to CityLens AI\nWorker code: $code\nFirst password: $password\nIn the app choose \"$role\", and sign in with the code and the password.';
  }

  @override
  String get done => 'Done';

  @override
  String get staffCloseTitle => 'Did the worker get the password?';

  @override
  String get staffCloseText =>
      'After this screen is closed it cannot be seen again.';

  @override
  String get staffCloseYes => 'Yes, close';

  @override
  String get staffErrorEmailInUse =>
      'This address belongs to another account. That account was not changed. Choose another address, or continue without an email.';

  @override
  String get staffErrorNotCreated =>
      'The account was not created, and nothing is left of it. You can try again.';

  @override
  String get staffErrorUnfinished =>
      'The connection broke in the middle, and it is not known whether the account was finished. Try again to continue from there.';

  @override
  String get staffErrorNotAllowed =>
      'This was not allowed. Make sure that you are signed in as a manager.';

  @override
  String get staffErrorNetwork =>
      'The server did not answer, so nothing was confirmed. Check the connection and try again.';

  @override
  String get staffLoginLabel => 'Worker code or email:';

  @override
  String get staffLoginRequired => 'Enter a worker code or an email';

  @override
  String get staffLoginInvalid =>
      'This does not look like a worker code (8 characters) or an email';

  @override
  String get staffLoginError => 'Wrong code, email or password';

  @override
  String get staffResetBody =>
      'Enter a worker code or an email, and we will send a link to reset the password.';

  @override
  String get staffResetSent =>
      'If this account has an email, a link was sent. If nothing arrives, ask your manager.';

  @override
  String get firstPasswordTitle => 'We recommend a new password';

  @override
  String get firstPasswordText =>
      'You signed in with the first password, which your manager also saw. A password that only you know protects the account better.';

  @override
  String get firstPasswordChange => 'Change now';

  @override
  String get firstPasswordKeep => 'Keep this password';

  @override
  String get removedAccountTitle => 'This account is no longer active';

  @override
  String get removedAccountText =>
      'The manager removed the access of this account. If this is a mistake, ask your manager.';

  @override
  String get noEmailYet => 'The account has no email';

  @override
  String get changeEmailTitle => 'Change the email';

  @override
  String get addEmailTitle => 'Add an email';

  @override
  String get changeEmailText =>
      'We send a link to the new address, and it counts only after you open the link. Then you may have to sign in again. The worker code does not change.';

  @override
  String get newEmailLabel => 'New email:';

  @override
  String get changeEmailButton => 'Send a link';

  @override
  String changeEmailWaiting(String email) {
    return 'Waiting for: $email. Open the link that was sent to this address.';
  }

  @override
  String get sameEmail => 'This is already the address of the account';

  @override
  String nameHelperStaff(int max) {
    return 'Up to $max characters. Your manager also sees the name';
  }

  @override
  String get driveSafety =>
      'The driver does not touch the phone while driving.';

  @override
  String driveChecking(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos are waiting for the AI…',
      one: 'AI is checking 1 photo…',
    );
    return '$_temp0';
  }

  @override
  String get driveFound => 'An issue was found in the last photo.';

  @override
  String get driveNoIssue => 'No issue in the last photo. It was deleted.';

  @override
  String driveNoAnswer(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'The AI did not answer about $count photos. They are waiting.',
      one: 'The AI did not answer about 1 photo. It is waiting.',
    );
    return '$_temp0';
  }

  @override
  String get drivePhotoNotUsed =>
      'The last photo was not saved. Take it again.';

  @override
  String get driveMoving =>
      'The vehicle is moving: photos are taken by themselves. Manual photos only when it stands.';

  @override
  String get driveNoSignal => 'No location. Waiting for a GPS signal…';

  @override
  String get driveLocationOff =>
      'Location services are off. Photos need a location.';

  @override
  String get driveLocationDenied =>
      'No location permission. Photos need a location.';

  @override
  String get driveCameraOpening => 'The camera is opening…';

  @override
  String get driveWaitingForAi => 'Too many photos are waiting for the AI.';

  @override
  String driveDailyLimit(int max) {
    return 'This phone took $max photos today, the most for one day. You can go on tomorrow.';
  }

  @override
  String get driveAiQuota =>
      'The free quota of the AI is used up for now. Taking photos stopped, and the unchecked photos are waiting.';

  @override
  String get checkAgain => 'Check again';

  @override
  String get deleteWaitingPhotos => 'Delete the unchecked photos';

  @override
  String get waitingPhotosDeleted => 'The unchecked photos were deleted';

  @override
  String get noFindings => 'No findings to review';

  @override
  String get noFindingsText =>
      'Issues that the AI finds in photos from the vehicle will wait here.';

  @override
  String get findingUnsure =>
      'The AI is not sure. Look carefully before you approve.';

  @override
  String get findingAlreadyKnown =>
      'Already known: there is an open issue of this type here. Approving adds to it.';

  @override
  String get findingNeedsPlace =>
      'The location is missing or not accurate. Choose it on the map before you approve.';

  @override
  String get findingOpenedIssue => 'Approved. A new issue was opened';

  @override
  String get findingJoinedIssue => 'Approved and added to an existing issue';

  @override
  String get findingRejected => 'Rejected. The photo was deleted';

  @override
  String get findingNotSaved =>
      'Could not save. The finding is still waiting, try again.';

  @override
  String findingsWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos are waiting for review',
      one: '1 photo is waiting for review',
    );
    return '$_temp0';
  }

  @override
  String get drivePaused => 'Paused';

  @override
  String driveSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count photos were deleted without a check, because the AI was too slow.',
      one: '1 photo was deleted without a check, because the AI was too slow.',
    );
    return '$_temp0';
  }

  @override
  String get correctFinding => 'Correct type and severity';

  @override
  String get findingCorrected => 'Corrected by you';

  @override
  String findingsKept(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other:
          'Photos you did not review stay only on this phone, blurred, and are deleted after $days days.',
    );
    return '$_temp0';
  }

  @override
  String get findingsNotKept =>
      'The photos could not be kept on this phone. Review them before you close the app.';

  @override
  String get logoutDeletesTitle => 'Log out and delete the photos?';

  @override
  String logoutDeletesMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count photos from the drive are still waiting for review. Logging out deletes them from this phone, and they cannot be restored.',
      one: '1 photo from the drive is still waiting for review. Logging out deletes it from this phone, and it cannot be restored.',
    );
    return '$_temp0';
  }

  @override
  String get logoutAndDelete => 'Log out and delete';

  @override
  String get reportFixedTooltip =>
      'Can\'t be changed: the issue is already fixed';

  @override
  String get reportTypeLocked =>
      'The type can\'t be changed, because this issue may have more reports. You can change the description.';

  @override
  String get changesNotSaved =>
      'The changes were not saved. Check the connection and try again.';

  @override
  String get villageMapTitle => 'Village map';

  @override
  String get noOpenIssues => 'No open issues in the village';

  @override
  String openIssuesShown(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count open issues',
      one: '1 open issue',
    );
    return '$_temp0';
  }

  @override
  String get seeItToo => 'I see it too';

  @override
  String get alreadyReported => 'You already reported this';

  @override
  String get meTooLabel => 'Me too';

  @override
  String get seenCounted =>
      'Thank you! You were counted, and the issue is now in \"My reports\".';

  @override
  String get seenClosed =>
      'This issue was already fixed, so you were not counted.';

  @override
  String get seenNotConfirmed =>
      'The server did not confirm. Check the connection and try again.';

  @override
  String fixedDaysAgo(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Fixed $days days ago',
      one: 'Fixed yesterday',
      zero: 'Fixed today',
    );
    return '$_temp0';
  }

  @override
  String get beforeLabel => 'Before';

  @override
  String get afterLabel => 'After';

  @override
  String get beforeAfterHint => 'Move the slider to compare before and after';

  @override
  String beforeAfterValue(int percent) {
    return '$percent% of the picture: before';
  }

  @override
  String get beforeAfterUnavailable =>
      'The before and after photos cannot be shown. There may be no connection, or no photos to compare.';

  @override
  String statusNewsOne(String type, String status) {
    return 'Update on your report: $type. The status is now: $status';
  }

  @override
  String statusNewsMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count of your reports were updated',
    );
    return '$_temp0';
  }

  @override
  String statusNewsOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Show the reports',
      one: 'Show the report',
    );
    return '$_temp0';
  }

  @override
  String get coverageTitle => 'Coverage map';

  @override
  String get coverageSubtitle => 'Which areas were scanned on drives, and when';

  @override
  String coverageRecent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count areas',
      one: '1 area',
    );
    return 'Scanned in the last 7 days: $_temp0';
  }

  @override
  String coverageAging(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count areas',
      one: '1 area',
    );
    return 'Scanned 8 to 14 days ago: $_temp0';
  }

  @override
  String coverageOld(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count areas',
      one: '1 area',
    );
    return 'Scanned more than 14 days ago: $_temp0';
  }

  @override
  String get coverageNever => 'An area without a mark was not scanned yet.';

  @override
  String get coverageEmpty =>
      'No area was scanned yet. Areas appear here after the crew drives in drive mode.';

  @override
  String get coverageLoadError => 'The coverage map could not be loaded.';

  @override
  String get repairChecking => 'The AI is checking the repair…';

  @override
  String get repairCheckingHint =>
      'Up to 10 seconds. Without an answer the task closes as usual.';

  @override
  String get repairNotFixedTitle => 'The AI says it is not fixed yet';

  @override
  String get repairUnsureTitle => 'The AI is not sure it is fixed';

  @override
  String get repairWarningText =>
      'The AI can be wrong, and you decide. Go back to the task, or choose a reason and close it.';

  @override
  String get repairReasonNotVisible =>
      'The repair cannot be seen because of the angle or the light';

  @override
  String get repairReasonTemporary => 'Temporary repair';

  @override
  String get repairReasonOriginal => 'The original photo does not fit';

  @override
  String get repairReasonOther => 'Other';

  @override
  String get repairBack => 'Back to the task';

  @override
  String get repairCloseAnyway => 'Close anyway';

  @override
  String get repairCheckTitle => 'AI check of the repair';

  @override
  String get repairResultFixed => 'Fixed';

  @override
  String get repairResultNotFixed => 'Not fixed';

  @override
  String get repairResultUnsure => 'Not sure';

  @override
  String get repairNotVerified =>
      'Not verified. The task was closed without an answer from the AI.';

  @override
  String repairConfidence(String result, int percent) {
    return '$result ($percent% confidence)';
  }

  @override
  String repairClosedBecause(String reason) {
    return 'Closed anyway. Reason: $reason';
  }

  @override
  String get repairNewPhotoUnchecked =>
      'This is the answer about an earlier photo. The last photo was not checked.';

  @override
  String get repairLoadError => 'The result of the check could not be loaded.';

  @override
  String get problemAction => 'Can\'t be done now';

  @override
  String get problemTitle => 'Why can\'t it be done now?';

  @override
  String get problemHint =>
      'The task leaves the route until the manager decides.';

  @override
  String get problemMissingMaterials => 'Missing materials';

  @override
  String get problemContractor => 'A contractor is needed';

  @override
  String get problemSafety => 'Safety hazard';

  @override
  String get problemWrongPlace => 'Wrong place';

  @override
  String get problemNotFound => 'No problem found';

  @override
  String get problemOther => 'Other';

  @override
  String get problemText => 'What is the problem?';

  @override
  String get problemAddPhoto => 'Add a photo (optional)';

  @override
  String get problemPhoto => 'Photo of the problem';

  @override
  String get problemSend => 'Send to the manager';

  @override
  String get problemSent => 'The problem was sent to the manager';

  @override
  String get problemAlreadyReported =>
      'A problem with this task was already reported and waits for the manager';

  @override
  String get problemWaiting =>
      'The task is out of the route and waits for the manager\'s decision';

  @override
  String problemPostponedTo(String date) {
    return 'The task was postponed and returns to the route on $date';
  }

  @override
  String get problemByYou => 'Reported by you';

  @override
  String get problemDecide => 'Decide';

  @override
  String get problemsLoadError => 'Can\'t load the tasks that need a decision';

  @override
  String get sectionNeedsDecision => 'Needs a decision';

  @override
  String get sectionNeedsDecisionHint =>
      'The crew could not do them. They are out of the route until you decide.';

  @override
  String get decisionRoute => 'Back to the route now';

  @override
  String get decisionRouteDone => 'The task is back in the route';

  @override
  String get decisionPostpone => 'Postpone to a date';

  @override
  String get decisionPostponeTitle => 'When does the task return to the route?';

  @override
  String get decisionNoRepair => 'Close without a repair';

  @override
  String get decisionNoRepairTitle => 'Close without a repair?';

  @override
  String get decisionNoRepairText =>
      'The issue will be closed and not counted as a repair. Residents will see \"Checked, no repair needed\". This can\'t be undone.';

  @override
  String get decisionNoRepairConfirm => 'Close';

  @override
  String get decisionNoRepairDone => 'The issue was closed without a repair';

  @override
  String get decisionNotConfirmed =>
      'The server did not confirm the decision. Check the connection and try again';

  @override
  String get decisionChangedMeanwhile =>
      'This changed in the meantime, so the decision was not saved. Check the list';

  @override
  String get statusNoRepair => 'Checked, no repair needed';

  @override
  String get reportNoRepairTooltip =>
      'Can\'t be changed: the issue was checked and closed';

  @override
  String routeLeftOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks are out of the route because of reported problems',
      one: '1 task is out of the route because of a reported problem',
    );
    return '$_temp0';
  }

  @override
  String get deleteAccountTitle => 'Delete account';

  @override
  String get deleteAccountOpen => 'Delete my account';

  @override
  String get staffAccountClosedByManagement =>
      'Only the management closes the account of a worker or a manager. Contact the head of the department.';

  @override
  String get deletedTitle => 'What is deleted';

  @override
  String get deletedAccount =>
      'The account: email, name, password and your \"I see it too\" list';

  @override
  String get deletedTexts => 'The text you wrote in your reports';

  @override
  String get deletedPhone =>
      'What the app kept about you on this phone, including reports that were not sent yet';

  @override
  String get keptTitle => 'What stays';

  @override
  String get keptIssues =>
      'The issues you reported, with the place, the type and the blurred photos';

  @override
  String get keptCount => 'The number of reporters of each issue';

  @override
  String get keptWhy =>
      'The village needs them for the repairs. Your name and email are not in them.';

  @override
  String deleteUnsentWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count reports were not sent yet. If you delete the account now, they may be deleted. To send them, go back and wait for a connection.',
      one: '1 report was not sent yet. If you delete the account now, it may be deleted. To send it, go back and wait for a connection.',
    );
    return '$_temp0';
  }

  @override
  String get confirmIdentityTitle => 'Confirm it is you';

  @override
  String get confirmWithGoogle =>
      'To continue, choose your connected Google account again.';

  @override
  String get deleteAccountButton => 'Continue to delete';

  @override
  String get deleteAccountConfirmTitle => 'Delete the account for ever?';

  @override
  String get deleteAccountConfirmBody =>
      'This cannot be undone, and the account cannot be restored.';

  @override
  String get deleteAccountConfirm => 'Delete for ever';

  @override
  String get accountDeleted => 'The account was deleted';

  @override
  String get deletionUnfinished =>
      'The deletion started but did not finish. Check the connection and delete again.';

  @override
  String get identityExpired =>
      'Too much time passed. Confirm again and continue.';

  @override
  String get shiftStartTitle => 'Shift start';

  @override
  String get startShift => 'Start shift';

  @override
  String get endShift => 'End shift';

  @override
  String get endShiftTitle => 'End the shift?';

  @override
  String get endShiftMessage =>
      'Open tasks stay in the route. The marks of what was taken are deleted.';

  @override
  String get shiftOnlyOnPhone =>
      'The shift is kept only on this phone. It is not a record of working hours.';

  @override
  String get shiftTasks => 'tasks';

  @override
  String get shiftUrgent => 'urgent';

  @override
  String get shiftKm => 'km (estimate)';

  @override
  String get shiftHours => 'hours (estimate)';

  @override
  String get routeMayBeOld =>
      'No connection. This is the last loaded route, and it may be old.';

  @override
  String get noSavedTasks =>
      'No connection, and no tasks are saved on the phone.';

  @override
  String get materialsTitle => 'What to take';

  @override
  String get materialsEstimate =>
      'The quantities are estimates. Mark what was taken. Tools, like a ladder, are not in the list.';

  @override
  String materialForTasks(String type, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'For $count tasks',
      one: 'For 1 task',
    );
    return '$_temp0: $type';
  }

  @override
  String materialsOther(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count tasks of type \"Other\" have no materials list. Check the task details.',
      one: '1 task of type \"Other\" has no materials list. Check the task details.',
    );
    return '$_temp0';
  }

  @override
  String unitBag25kg(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bags of 25 kg',
      one: '1 bag of 25 kg',
    );
    return '$_temp0';
  }

  @override
  String unitLitre(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count litres',
      one: '1 litre',
    );
    return '$_temp0';
  }

  @override
  String unitPiece(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pieces',
      one: '1 piece',
    );
    return '$_temp0';
  }

  @override
  String unitPair(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pairs',
      one: '1 pair',
    );
    return '$_temp0';
  }

  @override
  String get materialColdAsphalt => 'Cold asphalt';

  @override
  String get materialBitumenPrimer => 'Bitumen primer';

  @override
  String get materialStreetBulb => 'Streetlight bulb';

  @override
  String get materialLampFuse => 'Streetlight fuse';

  @override
  String get materialWasteBags => 'Strong waste bags';

  @override
  String get materialDisposableGloves => 'Disposable gloves';

  @override
  String get materialPavingStones => 'Paving stones';

  @override
  String get materialBeddingSand => 'Bedding sand';

  @override
  String get materialConcreteMix => 'Dry concrete mix';

  @override
  String get metricsNowTitle => 'Now';

  @override
  String get metricsPeriodTitle => 'For a period';

  @override
  String get periodLast7Days => 'Last 7 days';

  @override
  String get periodLast30Days => 'Last 30 days';

  @override
  String get periodThisMonth => 'This month';

  @override
  String get periodOwnDates => 'Choose dates';

  @override
  String get periodFrom => 'From date';

  @override
  String get periodTo => 'To date';

  @override
  String periodDates(String first, String last) {
    return '$first to $last';
  }

  @override
  String get periodNoData => 'No data for this period';

  @override
  String get periodOpened => 'Opened';

  @override
  String get periodFixed => 'Fixed';

  @override
  String get periodNoRepair => 'Closed without a repair';

  @override
  String get periodNoRepairNote => 'Not counted as fixed';

  @override
  String get periodResponse => 'Average response time';

  @override
  String get periodResponseDays => 'Average response time (days)';

  @override
  String get periodResponseHours => 'Average response time (hours)';

  @override
  String periodLessThan(String value) {
    return 'Under $value';
  }

  @override
  String get periodNothingFixed => 'Nothing was fixed in this period';

  @override
  String get periodNotMeasured => 'The closing time is not known yet';

  @override
  String periodMeasured(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'From opening to repair, over $count issues',
      one: 'From opening to repair, over 1 issue',
    );
    return '$_temp0';
  }
}
