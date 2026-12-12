# CityLens AI – Project Guide for Claude

## About this project
CityLens AI is a student project for the course "Smart Mobile App Development with AI"
(Kinneret College, 2026-27, Semester A). Students: Adham Safadi and Ali Tlawi.
Both students work on all parts (app, backend, AI). The work split written in the PRD is for the lecturer only.

The user (Ali) is a software engineering student and is new to Flutter and Dart.
Act as a senior mentor: explain what the code does and why, not only what to type.

The full requirements are in the PRD, a living document in this repo: `docs/PRD.md`
(v1.2, 8.12.2026, Hebrew). `docs/CityLens AI - PRD v1.2.pdf` is the submitted copy.
Older versions (v1.1, 23.11.2026) are outside the repo:
`C:\Users\win 11\OneDrive\Desktop\AI פיתוח אפליקציות מובייל חכמות עם\CityLens AI\`
See "Keeping the PRD up to date" below before any change to requirements or behavior.

## The product in short
The village maintenance crew becomes a "moving sensor":
- A phone in the crew vehicle takes one photo every 50 m (drive mode) and has a large "Capture now" button.
- A multimodal AI model classifies each (blurred) photo: issue type, severity 1-5, confidence 0-1,
  and a short description in Hebrew and Arabic (optional English). Returns fixed JSON.
- Residents report an issue with one photo; the AI suggests type, severity and description.
- A new report/detection of the same type within 30 m of an open issue is merged into that issue.
- Each open issue gets a priority score; the top 15 form the crew's daily route.
  Stop order is computed on the device (nearest neighbour + 2-opt, not an LLM).
- Faces and license plates are blurred on the device before saving or sending a photo.

Issue types (closed list): pothole, broken_light, waste, broken_sidewalk, other.
Issue status: received -> planned -> fixed. A rejected detection never becomes an issue.

Priority score:
`priorityScore = 10 * severity + 2 * min(reportersCount, 10) + min(waitingDays, 14)`
Issues marked urgent by the manager always come first.

## Roles and screens
| Role | Screens |
|---|---|
| Resident (default for every new account) | S-6 New report, S-7 My reports |
| Crew | S-2 Daily route, S-3 Drive mode, S-4 Detections review, S-5 Task details |
| Manager (can also do everything crew can) | S-8 Dashboard, S-5 Task details |
S-1 is login and language choice; S-9 is sign-up. Role comes from the account, never from user choice.
Login is email + password (phone SMS needs a paid plan) - see "Team decisions" below.
Login is implemented (Sprint 01): Firebase project `citylens-338cc`, role in Firestore
`users/{uid}.role`, AuthGate at "/" picks the home screen, rules in `firestore.rules`.
Crew/manager roles are set only in the Firebase console. Tests use test/fake_auth_repository.dart.

## Sprint 01 (due 15.12.2026)
Each student must spec AND fully implement at least 3 new features (6 total), one PRD per
feature in `docs/features/` with the responsible student's name, and commit from their own
GitHub account. Mock screens do not count. The repo must be Public with a README.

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
- FR-32: Ending a drive (S-3) needs a confirmation: the "End drive" button, the back
  arrow and the system back gesture all open a confirm dialog.
- NO PAYMENT: the project stays on the free Firebase Spark plan. No billing account.
  Do not add anything that requires Blaze or a Google Cloud billing account:
  - Phone/SMS auth (needs Blaze) -> email + password with Firebase Authentication
    (decided 12.12.2026, PRD open question 10, FR-1): self sign-up (new account = resident),
    password min 6 characters, "Forgot password" sends a reset email.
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
    keeps the API key out of the app). Which Gemini model is still open (question 1).
  - Push notifications on status change need a server -> status updates live in the app
    through Firestore listeners (FR-8).
- The extra platform folders (linux, macos, web, windows) are kept on purpose. Do not delete them.
  Target platforms for the product are still Android and iOS.
- TODO (M6, iOS build): replace the default iOS app icon with the CityLens logo
  (assets/branding/app_icon.svg). The Android adaptive icon is already done.

## Keeping the PRD up to date (mandatory)
`docs/PRD.md` is the living PRD (currently v1.2, Hebrew).
- Every change to requirements, team decisions, screens or app behavior must update
  `docs/PRD.md` IN THE SAME COMMIT as the code change.
- Write the PRD text in Hebrew only. No Arabic characters anywhere in the PRD
  (not even example UI strings).
- Add each change as a short line under "שינויים שטרם פורסמו" in section 1, and mark
  changed or new items in the relevant sections with "(עודכן ב-1.x)" / "(חדש ב-1.x)",
  where x is the next version number (the next one is 1.3).
- Keep FR/US/NFR/R IDs stable. Never renumber; new items get the next free number.
- Do not regenerate the PDF. It is built separately before each submission.
- If a code change contradicts the PRD, stop and ask before choosing which one is right.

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

Main data entities: User, Report, Issue, Photo, DriveSession, Detection, DailyRoute, RouteStop, Notification.

## Milestones
- M2 by 12.12.2026: project setup, login, roles, languages (he/ar, RTL), navigation by role.
- M3 by 26.12.2026: resident report, AI classification, duplicate merge, my reports.
- M4 by 09.01.2027: priority score, daily route, task details, closing with "after" photo, notifications.
- M5 by 23.01.2027: drive mode, detections review, blurring.
- M6 by 06.02.2027: dashboard and metrics, offline mode, iOS build, pilot.
- M7: presentation and final submission.

Build the end-to-end core flow first (report -> AI -> task -> close), then drive mode and blurring.

## Known risks to keep in mind
1. Never put an AI API key or any secret inside the Flutter app or in git.
2. No budget - see "Team decisions". Before adding any service, check it works on the free plan.
3. There is no ready on-device license-plate detector in ML Kit. Blurring needs an early feasibility test.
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
6. Git: the project is on a private GitHub repo shared with Adham (and later the lecturer).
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
