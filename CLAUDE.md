# CityLens AI – Project Guide for Claude

## About this project
CityLens AI is a student project for the course "Smart Mobile App Development with AI"
(Kinneret College, 2026-27, Semester A). Students: Adham Safadi and Ali Tellawi.
Both students work on all parts (app, backend, AI). The work split written in the PRD is for the lecturer only.

The user (Ali) is a software engineering student and is new to Flutter and Dart.
Act as a senior mentor: explain what the code does and why, not only what to type.

The full requirements are in the PRD, a living document in this repo: `docs/PRD.md`
(v1.5, 29.12.2026, Hebrew). Its submitted PDF is `docs/PRD.pdf` (older versions are in git history).
Each product area has one folder `docs/product/A<n>-<name>/` with its .md, its .pdf and its
Sprint feature docs (SF-*.md); `A0-platform/` holds platform features. Index: `docs/product/README.md`.
Glossary: Feature (פיצ'ר) = SF-x only. Product area (תחום) = A0–A5.
Feature-doc template: `docs/templates/feature-template.md`.
Older versions (v1.1, 23.11.2026) are outside the repo:
`C:\Users\win 11\OneDrive\Desktop\AI פיתוח אפליקציות מובייל חכמות עם\CityLens AI\`
See "Keeping the PRD up to date" below before any change to requirements or behavior.

## The product in short
The village maintenance crew becomes a "moving sensor":
- A phone in the crew vehicle takes one photo every 50 m (drive mode) and has a large "Capture now" button.
- A multimodal AI model classifies each (blurred) photo: issue type, severity 1-5, confidence 0-1,
  and a short description in Hebrew and Arabic (optional English). Returns fixed JSON.
- Residents report an issue with one photo (up to three, FR-73); the AI suggests type, severity and description.
- A new report/detection of the same type within 30 m of an open issue is merged into that issue.
- Each open issue gets a priority score; the top 15 form the crew's daily route.
  Stop order is computed on the device (nearest neighbour + 2-opt, not an LLM).
- Faces and license plates are blurred on the device before saving or sending a photo.

Issue types (closed list): pothole, broken_light, waste, broken_sidewalk, other.
Issue status: received -> planned -> fixed (the manager can take planned back to received, SF-17). A rejected detection never becomes an issue.

Priority score (PRD 1.4):
`priorityScore = 10 * severity + 2 * min(reportersCount, 10) + min(waitingDays, 14)
                 + 8 * nearSensitivePlace + 5 * rainTomorrow` (both 0/1; weights tuned in the pilot)
Issues marked urgent by the manager always come first. If Overpass/Open-Meteo fail, the boost is 0
and the route still works (NFR-21).

## Roles and screens
| Role | Screens |
|---|---|
| Resident (default for every new account) | S-6 New report, S-7 My reports, S-9 Village map (SF-22) |
| Crew | S-10 Shift start (SF-26, FR-44; home before a shift), S-2 Daily route, S-3 Drive mode, S-4 Detections review, S-5 Task details |
| Manager (can also do everything crew can) | S-8 Ops room ("חדר מצב", was Dashboard; PRD 1.4), S-5 Task details, S-13 Workers and S-14 Add a worker (SF-21) |
S-3 and S-4 (SF-12, `lib/features/drive_mode/`) are OFF by default: build flag `--dart-define=DRIVE_MODE=true`, for crew and
manager. Without it `CityLensApp.drive` is null, there is no "Start drive" on S-2, and `canOpenRoute` blocks both routes. Do not
turn it on for users before the plate blur was checked on a real car (R-3).
S-0 is the role choice before login (FR-70, an improvement of SF-1): remembered on the phone, it only adapts S-1 and never
gives a role. A signed-in user never sees it; Back on S-1 returns to it.
S-1 is login and language choice; S-11 is sign-up (PRD 1.4; was S-9 in the login branch).
S-15 is "Delete my account" (SF-25), residents only, opened from S-12.
S-12 is the personal area (SF-7, `lib/features/profile/`), for every role, opened from the side menu.
It uses the new layout: `PlainHeader`, rounded cards, appearance and language buttons.
Role comes from the account, never from user choice.
Login: email + password (decided 11.12.2026). Google sign-in (SF-18, residents, Android only) is built but OFF: build flag
`--dart-define=GOOGLE_SIGN_IN=true`. Do not turn it on before the steps in `docs/dev/google-sign-in.md` are done, in that order.
Crew and managers stay on email + password.
Login is implemented on Firebase Auth (Sprint 01, SF-1): email + password, self sign-up as resident,
password reset by email. Firebase project `citylens-338cc`, app ID `com.citylensai.app` (Android and iOS),
role in Firestore `users/{uid}.role`, AuthGate at "/" picks the home screen, rules in `firestore.rules`.
Manager roles are set only in the Firebase console; a manager adds crew in the app (SF-21). Tests use test/fake_auth_repository.dart.

## Team decisions 11.12.2026 (published in PRD 1.4, 15.12.2026)
- Product direction: the manager and the crew are the center ("עיניים, מוח וידיים"):
  A1 drive mode = eyes, A5 = brain, A4 = hands. The resident is a second source of reports.
- Product areas (not "features"): A1 drive mode, A2 resident report, A3 village map, A4 smart shift
  ("המשמרת החכמה"), A5 ops room ("חדר המצב של המנהל"); A0 = platform. Flagship areas: A1 and A5.
  A3 is a shared map layer. "Feature" (פיצ'ר) means only the Sprint features SF-1..SF-6.
- New features are ADDED as FR-37..FR-51 (Should/Could only); the original PRD stays the base.
  Build the base first, the addition second (R-19).
- Login: email + password (FR-1, open question 10 answered); Google later.
- Live crew location (FR-42): only during an active shift, only the last point, cleared at shift
  end, never used to evaluate workers (NFR-20).
- Sprint 01 = milestone M2, due 15.12.2026: SF-2, SF-3, SF-4 Ali; SF-1, SF-5, SF-6 Adham
  (owners of SF-1 and SF-4 swapped on 12.12.2026; PRD section 15; SF docs live in their parent
  area folder). Adham writes and commits SF-1 (A0-platform/SF-1-login-roles-language.md),
  SF-5 (A4-smart-shift/SF-5-task-close-ghost.md) and SF-6 (A5-ops-room/SF-6-ops-room.md) himself.

## Sprint 01 (due 15.12.2026)
Each student must spec AND fully implement at least 3 new features (6 total), one feature PRD per
SF in its parent area folder under `docs/product/` with the responsible student's name, and commit
from their own GitHub account. Mock screens do not count. The repo has a README and is
PUBLIC (since 15.12.2026): anything pushed is visible to everyone.

## Team decisions (recorded in PRD v1.2, 8.12.2026)
These decisions changed PRD v1.1 and are now part of `docs/PRD.md` v1.2.
New decisions go into the PRD as well (see "Keeping the PRD up to date").
- App languages: Hebrew (default), Arabic AND English. he/ar are RTL, en is LTR (FR-2).
  Translation files: app_he.arb, app_ar.arb, app_en.arb.
- The AI output also includes an optional `descriptionEn` (English UI falls
  back to `descriptionHe` when it is missing).
- FR-31: Residents can EDIT and DELETE their own reports on S-7, only while the
  status is "received" (planned/fixed = locked). Editable: issue type and description
  (max 120 characters, like FR-5) only; photo and location are fixed (the 30 m merge
  depends on the location) - to fix them, delete and send a new report.
  Delete asks for confirmation and offers Undo for 5 seconds.
  In the backend, edit/delete must update the merged issue in a Firestore transaction,
  and security rules allow it only for the owner while status == received.
  SF-19 (Ali, IN DEVELOPMENT, PRD 1.6 unpublished) builds the EDITING only: `ReportRepository.edit`. The type changes only for the
  first report of an issue with one reporter, together with the issue. Deleting is not built: rules alone cannot make it safe
  (SF-19 document, section 5). Its rules are live since 1.1.2027.
- FR-32: Ending a drive (S-3) needs a confirmation: the "End drive" button, the back
  arrow and the system back gesture all open a confirm dialog.
- NO PAYMENT: the project stays on the free Firebase Spark plan. No billing account.
  Do not add anything that requires Blaze or a Google Cloud billing account:
  - Phone/SMS auth (needs Blaze) -> email + password with Firebase Authentication
    (decided 11.12.2026, PRD 1.4, open question 10, FR-1): self sign-up (new account = resident),
    password min 6 characters, "Forgot password" sends a reset email; Google Sign-In later.
  - Cloud Storage for Firebase (needs Blaze) -> photos are stored in Cloud Firestore:
    one document per photo in a `photos` collection, as a Bytes field (not Base64),
    blurred, resized to max 1280 px on the long side, JPEG, target <= 300 KB and always
    < 900 KB (1 MiB document limit). Issues/reports keep only the photo id (PRD section 11).
  - Cloud Functions (needs Blaze) -> no server code; logic such as merging runs
    in the app with Firestore transactions; permissions are enforced in Firestore
    security rules (NFR-5).
  - Google Maps SDK / Routes API (need billing) -> flutter_map + OpenStreetMap.
    Stop order is computed on the device: nearest neighbour, then 2-opt, urgent issues
    first; distance = air distance x 1.3, ETA at 25 km/h + 15 min per stop (PRD section 11).
    Navigation opens Waze/Google Maps with url_launcher (FR-14).
  - AI -> Firebase AI Logic with the Gemini Developer API free tier (works on Spark and
    keeps the API key out of the app). Which Gemini model is still open (question 1);
    Sprint 01 uses gemini-3.5-flash-lite with MINIMAL thinking, for speed (US-1: 10 s).
    Measured on a real phone 13.12.2026: gemini-3.8-flash ~60 s (default thinking),
    15.5 s (LOW; it refuses MINIMAL); gemini-3.5-flash-lite 4.6 s. Model and thinking
    level are constants in lib/features/report/classification_prompt.dart.
  - Push notifications on status change need a server -> status updates live in the app
    through Firestore listeners (FR-8).
- The extra platform folders (linux, macos, web, windows) are kept on purpose. Do not delete them.
  Target platforms for the product are still Android and iOS.
- Appearance (SF-10, FR-66, 22.12.2026): light, dark or follow the phone (default). Module:
  `lib/features/appearance/`. The design credit appears once, at the top of SF-10: do not repeat or change it.
  The only source of colours is `lib/theme.dart`
  (`buildLightTheme`, `buildDarkTheme`, `context.appColors`). Brand colours: `#133533` dark teal, `#FFF2F3` light
  background, `#8AB5B2` calm teal, `#D67D53` terracotta (AI, urgent), `#3D212E` plum. Changed by us after a
  review on 23.12.2026 (marked "ours" in theme.dart, with the original value): light cards `#FFFDFC` and border
  `#DCC3C8`; dark cards, sheets, dialogs and side menu `#0C2625`, border `#2F5C58`, top bars `#0A2120` to `#0D2A28`;
  text on terracotta `#102D2B`; dark severity 5 `#D62424`. In dark mode plum is only a small accent.
  Never write a fixed colour in a widget: `test/contrast_test.dart` and `test/contrast_messages_test.dart` check
  4.5:1 in both modes. Camera screens stay black. The start screen colours
  are repeated in `android/.../res/values*/colors.xml` and `MainActivity.kt`; change them together.
  App icon: the source is `assets/branding/app_icon.svg`. The Android, iOS and macOS icons are made from it (web and
  Windows still have the Flutter icon). Change them together. In the Android adaptive icon the drawing stays inside the 66 dp safe circle;
  the iOS icons have no transparency and no rounded corners. TODO (M6): check it on an iPhone.
- Login and sign-up (S-1, S-11) share `AuthLayout` (`lib/features/auth/auth_layout.dart`), the new
  layout: plain background, no top bar, form in a card. On screens
  lower than 700 it is tighter, so S-1 fits 360x640 without scrolling (`test/auth_layout_test.dart`). S-0 and Google
  sign-in were added later (SF-1, SF-18).
- The crew screens S-2 and S-5 use the new layout too: `PlainHeader`
  (`lib/widgets/plain_header.dart`, the title is never cut) instead of `GradientAppBar`, and on S-2 `MapAboveList`, which
  gives the map the height that keeps the first task visible (`test/crew_layout_test.dart`).
- The resident screens S-6, S-7 and the location picker also use `PlainHeader` and rounded cards
  (`test/resident_layout_test.dart`). Left out of that design on purpose: street names (we do not know them).
  The resident chooses a severity only when the AI gave none (`severity_picker.dart`, PRD 1.6); an AI severity is never editable.
- The ops room S-8 uses `PlainHeader`, `RoundedTabs`, `SidewaysRow` (filters), `IssueCard` and `OpenByTypeChart`
  (`test/ops_layout_test.dart`). Its map markers show the severity number, not the type icon.
- SF-17 (Ali, IN DEVELOPMENT, PRD 1.6 unpublished): the S-8 tab "Status and tasks" (`status_tab.dart`), planning an issue
  (received <-> planned, manager only) and a chart of the last 7 days. "Planned" means approved for work, never a date; the
  daily route does not depend on it. Escalations (FR-47) will be a section inside this tab, not a fourth tab. "Last 7 days"
  is today and the 6 days before, whole days: always use `recent_days.dart`. Changes to an issue go through
  `runIssueUpdate` (`issue_update.dart`: offline, closed meanwhile, already done).
  Its rules are live since 1.1.2027.
- Village map (SF-22, Ali, IN DEVELOPMENT, PRD 1.6 unpublished): `lib/features/village_map/`, S-9, residents only. "I see it too"
  is one transaction of three documents (issue + 1, `reporters/{uid}` = `{seen: true}`, `users/{uid}/seenIssues/{issueId}` with the
  day only). A reporter record can therefore have no `reportId`. The "after" photo has the id `<issueId>-after`
  (`IssueRepository.afterPhotoId`): S-9 finds it that way, so never give it another id. Account deletion (SF-25) must also delete
  `seenIssues`. Its rules are live since 1.1.2027.
- Status messages (SF-23, Ali, IN DEVELOPMENT): `lib/features/status_news/`, residents only. `StatusNews` compares each issue with
  the last status the resident was told about (`SeenStatusStore`, on the phone, deleted at the sign-out). The message shows only on
  S-6, S-7 and S-9, never over a dialog, a sheet or a camera (`TopRouteObserver`): a new full-screen route without a name hides it.
- Coverage map (SF-15, Ali, IN DEVELOPMENT, PRD 1.6 unpublished): `lib/features/coverage/`. `coverageCells/{geohash7}` holds only
  `lastScannedAt` (server time): never add a worker, a drive or a place. `DriveCoverage` saves all areas of a drive together at its
  end, so the times do not show the way, and in a transaction, so nothing waits offline and gets a wrong time. Recording exists
  only with DRIVE_MODE; the layer on S-8 (off by default, managers only) is in every build.
  Its rules are live since 1.1.2027.
- AI check of the repair (SF-24, Ali, moved from Adham, IN DEVELOPMENT, PRD 1.6 unpublished): `lib/features/close_task/repair_*.dart`.
  The answer and the reason are optional fields of `issueClosures/{issueId}`, never of the issue: residents read issues. The issue
  keeps `not_verified`. It never blocks a closing, and asks the AI once for each new "after" photo, at most 3 for one task (`RepairChecker`, FR-91). No answer after an
  earlier warning: the warning is saved with the reason `new_photo_unchecked`, which the crew cannot choose. Closed without a
  repair (SF-8): no check, no card (`RepairCheckCard` only when `!issue.noRepair`), and the rules refuse an answer.
  Its rules are live since 1.1.2027.
- Accepted for the pilot (1.1.2027): R-40, R-42, no village limit for the coverage map, no undo for "I see it too", and the limits
  listed in SF-15 and SF-23.
- Problems with a task (SF-8, Adham, IN DEVELOPMENT, PRD 1.6 unpublished): `lib/features/task_problems/`. `taskProblems/{issueId}`
  is for staff only (it says who reported); the issue stays public and its status does not change. Every route leaves out the tasks
  for which `TaskProblem.keepsOutOfRoute` is true. Closing without a repair is status `fixed` plus `noRepair: true`, because old apps
  know no other status: show a status with `issue.statusLabel` or `StatusChip(noRepair:)`, and count repairs with `fixedDaysAgo`.
  Decisions of the manager are transactions, never kept offline.
  Its rules are live since 1.1.2027.
- Delete my account (SF-25 = N1, Adham, IN DEVELOPMENT, PRD 1.6 unpublished): `lib/features/delete_account/`, S-15, residents only.
  Order: `users/{uid}` first (the rules open the rest only when it is gone), then the texts and `seenIssues`, the Auth account LAST.
  Issues, blurred photos, `reporters` and `reportersCount` stay. New data of an account must be added to `AccountDocuments`, and
  new data on the phone to `PhoneCleanup`, which also empties Firestore's own copy.
  Its rules are live since 1.1.2027.
- Shift opening (SF-26, Adham, IN DEVELOPMENT, PRD 1.6 unpublished): `lib/features/shift_start/`. `CrewHome` is the home of a worker at
  "/": S-10 without a shift, S-2 during one, with ONE `DailyRouteController`, so never compute the totals again. `ShiftController`
  keeps the shift only on the phone (`ShiftStore`, one per user id, kept at the sign-out, over after 16 hours): never send it to
  Firestore, never show it to the manager, never call it working hours (NFR-36). Managers have no shift. The materials table is the
  constant in `materials.dart` (estimates; `code` is saved on phones, never change it). Without `shiftStore` in `CityLensApp`
  (older tests) a worker starts on S-2.
- Metrics for a period (SF-27, Adham, IN DEVELOPMENT, PRD 1.6 unpublished): `period_metrics.dart` and `period_section.dart` in
  `lib/features/ops_room/`, in the S-8 tab "Metrics" under "Now". Count days only with `calendarDaysAgo`, `closedDaysAgo` and
  `fixedDaysAgo` (`recent_days.dart`), so "last 7 days" equals the card and the chart. `noRepair` is an own number, never fixed and
  never in the average. FR-26 is partly done: findings exist only on the phone, so never show the share of approved findings.
- Future, NOT in this project (decided 1.1.2027, do not build): fourth role and teams (FR-84), live crew location (FR-42), voice
  note (FR-46), monthly and weekly report (FR-28, FR-51), neighbourhood index (FR-50), manual merge (FR-11), community
  confirmations (FR-35), iOS work (so the "M6, iOS build" TODOs here wait too).
- Photos of a report (SF-2, FR-73 to FR-76, PRD 1.6 unpublished): up to 3, camera or gallery; only the main one goes to the AI.
  A gallery photo always needs the place confirmed on the map. Extra ids are in `reports/{id}.extraPhotoIds`, only when there are
  any. Staff see all photos through `IssuePhotos`. Crew and managers also report from the side menu.
  Its rules are live since 1.1.2027.
  TODO (M6, iOS build): `NSPhotoLibraryUsageDescription` in Info.plist.
- Staff accounts (SF-20, SF-21, Ali, IN DEVELOPMENT, PRD 1.6 unpublished): `lib/features/staff/`. A worker has a fixed code
  (`staffCodes/{code}`: public `get`, never `list`, so it holds only uid and addresses) and a first password that is shown once
  and never stored or logged. A worker without an email has a hidden address (`isHiddenEmail`): never show it, use
  `AppUser.hasEmail`. New accounts are made in a second Firebase app (`second_auth.dart`). `users/{uid}.active == false` switches
  a worker off; a missing field means active. Changes that must not look finished offline use a transaction.
  A refusal by the rules is never a success: a code and a password are shown only after both documents were read back.
  Its rules are live since 1.1.2027.
  TODO (real project): password reset, email change and undo links by real email, and whether Auth accepts `.invalid`.
- Maps with several markers use `MarkersMap` (`lib/widgets/markers_map.dart`): it leaves room for the markers and for
  the OpenStreetMap credit, which is drawn above them. Dark maps: `darkMapFilter` in theme.dart, on the same tiles.
- Drive mode (SF-12): "Capture now" works only while the vehicle stands (`MotionDetector`; when in doubt "moving"). Photos are
  blurred at 1920 px and saved at 960 px. Photos and findings live in one `FindingsBox` that belongs to one account. At most 150
  photos per phone per day, one AI call each; `UnavailableReason.quota` stops it. SF-13: automatic photos (`DriveProgress`, every
  50 m and at least 7 s apart). When 10 photos wait for the AI, the oldest automatic one is dropped, never one taken by hand.
  SF-14: `DriveFileStore` keeps every unreviewed photo in a file (same private no-backup folder as SF-9, one folder per account),
  from before the AI sees it until it is reviewed; 7 days at most, deleted at every sign-out. Account deletion (N1) must delete
  this folder too. Every change to a finding goes through `FindingsBox`, which writes the file.
- TODO (M6, iOS build): answer `keepOn` on the channel `com.citylensai.app/screen` (isIdleTimerDisabled).
- TODO (M6, iOS build): make the iOS start screen follow the phone's light / dark mode (Android is done).
- TODO (M6, iOS build): face detection (google_mlkit_face_detection, SwiftPM) needs
  `GoogleMVFaceDetectorResources.bundle` added to the Xcode Runner target
  (Build Phases > Copy Bundle Resources), from the d-date/google-mlkit-swiftpm release that
  matches the plugin (see the plugin README). Without it face detection fails on iOS and the
  photo is not saved (fails closed). iOS deployment target stays 15.0.
- TODO (M6, iOS build): plate blurring uses google_mlkit_text_recognition (Latin script). Like faces,
  iOS needs `LatinOCRResources.bundle` (same d-date/google-mlkit-swiftpm release) in the Runner target's
  Copy Bundle Resources. Without it text recognition fails and no photo is saved (fails closed).
- Unsent reports (SF-9, 23.12.2026): `SafeReportRepository` keeps every report in a file (`unsent_report_store.dart`,
  Android `noBackupFilesDir`) before it is sent, until it is on the server or in Firestore's queue. The file format has a
  version: later versions must keep reading version 1. Account deletion (N1) must delete this folder too.
- TODO (M6, iOS build): answer `noBackupFolder` on the channel `com.citylensai.app/private_storage` in AppDelegate.swift
  (a folder marked `isExcludedFromBackup`). Until then iOS keeps no copy, and closing the app during "Sending…" can lose
  a report.
- TODO (M6): full App Check. Sprint 01 (decided 13.12.2026): App Check is UNENFORCED for every
  service, including Firebase AI Logic (service id firebaseml.googleapis.com, set with the App
  Check REST API, since the console has no "Unenforce" button), so AI classification works on any
  phone. Instead, AI Logic "Enforce authenticated-users mode" is ON: Gemini answers only signed-in
  users (firebase_ai sends the Firebase Auth ID token). The App Check SDK stays in the app (debug
  provider in debug builds), but the Gemini calls ask for no App Check token
  (lib/features/report/lenient_app_check.dart, realTokensEnabled = false): firebase_ai does not catch a
  failing token request, so on an unregistered phone the call was never sent. M6: set
  realTokensEnabled = true. Risk: a signed-in user could use up the free daily Gemini quota (no
  cost on Spark; classification then falls back to manual). Play Integrity registration failed:
  it needs the app to come from Google Play. For M6: link the app in Play Console for Play
  Integrity; App Attest needs a paid Apple Developer account (conflicts with NO PAYMENT - decide);
  then set AI Logic back to ENFORCED and consider Firestore too.
- TODO (after the Sprint 01 grade): rewrite the git history with `git filter-repo` to remove the
  students' ID numbers (removed from the files on 15.12.2026, but still in old commits, including
  old versions of docs/PRD.md, docs/PRD.pdf and docs/product/archive/feature1.*). Coordinate with
  Adham first: it needs a force-push, a fresh clone on both computers, and a check of the release
  tag. Never write the numbers themselves in the repo, commits or PRs.

## Keeping the PRD up to date (mandatory)
`docs/PRD.md` is the living PRD (currently v1.5, Hebrew).
- Every change to requirements, team decisions, screens or app behavior must update
  `docs/PRD.md` IN THE SAME COMMIT as the code change.
- Write the PRD text in Hebrew only. No Arabic characters anywhere in the PRD
  (not even example UI strings).
- Add each change as a short line under "שינויים שטרם פורסמו" in section 1, and mark
  changed or new items in the relevant sections with "(עודכן ב-1.x)" / "(חדש ב-1.x)",
  where x is the next version number (the next one is 1.6).
- Keep FR/US/NFR/R IDs stable. Never renumber; new items get the next free number.
- Do not regenerate the PDF. It is built separately before each submission.
- Published PDFs live next to their .md (docs/PRD.pdf, docs/product/A<n>-<name>/A<n>-<name>.pdf);
  they are built by Claude in claude.ai. Do not edit or rebuild them.
- If a code change contradicts the PRD, stop and ask before choosing which one is right.
- docs/product/**/*.md must be updated in the same commit as any PRD change that affects that
  product area or feature. These docs only summarize the PRD: same IDs and names, no new requirements.

## Tech stack (PRD v1.2, all on the free plan)
- Flutter / Dart, Android (8.0+) and iOS (15+) from one codebase.
- Firebase Authentication (email + password), Cloud Firestore (data AND
  compressed photos), Firebase App Check.
- AI: Firebase AI Logic with the Gemini Developer API (no API key in the app).
- Maps: flutter_map + OpenStreetMap (with attribution). Stop order computed on the device.
  Navigation through url_launcher (Waze / Google Maps).
- On-device face / text detection for blurring.
- Removed in v1.2 (need billing): Firebase Storage, Cloud Functions, Cloud Messaging,
  Google Maps SDK, Google Routes API.

Main data entities: User, Report, Issue, Photo, DriveSession, Detection, DailyRoute, RouteStop, Notification,
IssueClosure, IssueConfirmation; new in PRD 1.4: CrewShift, CoverageCell, SensitivePlace, MaterialType,
IssueTypeCost, TaskNote.

## Milestones
PRD 1.4. M2 is the course's Sprint 01; later dates are estimates (2-week sprints).
- M2 = Sprint 01, by 15.12.2026: SF-1..SF-6 (login, roles, languages; resident report with AI;
  smart priority; daily route from real data; task details and closing; basic ops room).
- M3 = Sprint 2, ~29.12.2026: drive mode, detections review, blurring (faces + plates), FR-37, FR-38.
- M4 = Sprint 3, ~12.01.2027: merge, edit/delete in my reports (the read-only S-7 list is in Sprint 01, SF-2), status notifications, FR-36, FR-42, FR-47, FR-33, FR-34.
- M5 = Sprint 4, ~26.01.2027: metrics, offline mode, FR-48, Could items if time allows.
- M6 ~09.02.2027: iOS build, testing, pilot.
- M7: presentation and final submission.

Build the end-to-end core flow first (report -> priority -> route -> close), then drive mode.

## Open questions (not decided yet)
- Which village is the pilot village (PRD open question 15)? Until it is chosen, the map centre is a TEMPORARY constant
  (Kinneret Academic College area) in lib/location/village.dart. Set the real centre there.
  When the village is chosen, also update in the same file `depot` and `villageBounds` (the
  Overpass search box, SF-3), and regenerate `assets/data/sensitive_places.json` (the bundled
  snapshot of sensitive places, built from the Kinneret area on 13.12.2026): run the query from
  `overpassQuery()` in lib/features/priority/places_source.dart, keep only the four PRD types (same tag
  mapping as `placeTypeOf`), drop the names, and set `fetchedAt` to the answer's OSM timestamp.

## Known risks to keep in mind
1. Never put an AI API key or any secret inside the Flutter app or in git.
2. No budget - see "Team decisions". Before adding any service, check it works on the free plan.
3. There is no ready on-device license-plate detector in ML Kit. Plates are found with ML Kit text
   recognition (Latin) plus a "when in doubt, blur" rule: any number with 6 or more digits, on one
   line or two neighbouring lines (lib/media/plate_text.dart). Dates and phone numbers are blurred too.
   A plate the phone cannot read (far, dark, sharp angle) is still missed, even if a person can read
   it; test on real village photos before the pilot (R-3).
4. The 30 m merge needs geo queries (geohash) and a Firestore transaction to avoid duplicate issues.
5. The scope is large for two first-time Flutter developers. Keep the MVP small.

## Language rules (strict)
- Source code (identifiers, comments, prompts, commit messages, file names): English only.
- Submitted documents (reports, presentations, PRD): Hebrew or English only. Never Arabic.
- Inside the app, Arabic IS allowed and required as product content: the Arabic translation
  file (for example `lib/l10n/app_ar.arb`) and the AI output field `descriptionAr`.
  Hebrew UI text goes in `app_he.arb`, English in `app_en.arb`.
  Never hard-code user-facing text in widgets.
- In chat with Ali you may use Arabic, Hebrew or English. Ali's native language is Arabic.

## How to work with Ali (mandatory)
1. Before writing code or changing files for a new or unclear request:
   state what you understood, present a concrete plan (files, steps, assumptions, edge cases),
   and wait for confirmation.
2. If something in the request conflicts with the PRD, the course material, or good practice
   (bugs, security issues, API key exposure, privacy), stop and explain the problem clearly.
3. Explain new Flutter/Dart concepts briefly when you use them for the first time.
4. Once a feature works, suggest practical improvements that fit the scope.
5. Do not delete files without asking.
6. Git: the project is on a GitHub repo shared with Adham. It is PUBLIC (since 15.12.2026), so
   check every commit, PR and release for secrets, passwords and personal data.
   Suggest a commit after each feature that works and passes `flutter analyze`.
   Commit messages in English, short and clear. Never commit secrets.
   Do not push or force-push without asking.

## Coding conventions
- Follow the Flutter style taught in the course lectures (lib/ structure, widgets, navigation, state).
- Keep `flutter analyze` free of warnings (flutter_lints).
- Small, focused widgets and files. Business logic outside of widgets.
- All UI must work right-to-left and with text scaled up to 130%.
- Touch targets at least 48x48, text at least 16.

## Development environment
- Windows. Project path: `C:\dev\citylens_ai` (kept outside OneDrive on purpose).
- Useful commands: `flutter pub get`, `flutter analyze`, `flutter test`, `flutter run`.
