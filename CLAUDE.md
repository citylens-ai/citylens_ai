# CityLens AI – Project Guide for Claude

## About this project
CityLens AI is a student project for the course "Smart Mobile App Development with AI"
(Kinneret College, 2026-27, Semester A). Students: Adham Safadi and Ali Tlawi.
Both students work on all parts (app, backend, AI). The work split written in the PRD is for the lecturer only.

The user (Ali) is a software engineering student and is new to Flutter and Dart.
Act as a senior mentor: explain what the code does and why, not only what to type.

The full requirements are in the PRD (v1.1, 23.11.2026). It is outside this repo:
`C:\Users\win 11\OneDrive\Desktop\AI פיתוח אפליקציות מובייל חכמות עם\CityLens AI\`

## The product in short
The village maintenance crew becomes a "moving sensor":
- A phone in the crew vehicle takes one photo every 50 m (drive mode) and has a large "Capture now" button.
- A multimodal AI model classifies each (blurred) photo: issue type, severity 1-5, confidence 0-1,
  and a short description in Hebrew and Arabic. Returns fixed JSON.
- Residents report an issue with one photo; the AI suggests type, severity and description.
- A new report/detection of the same type within 30 m of an open issue is merged into that issue.
- Each open issue gets a priority score; the top 15 form the crew's daily route.
  Stop order comes from Google Routes API (not from an LLM).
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
S-1 is login and language choice. Role comes from the account, never from user choice.
The login method is changing (phone SMS needs a paid plan) - see "Team decisions" below.

## Team decisions (1.12.2026) - these override PRD v1.1
The PRD is a living document. v1.1 is a first version; a v1.2 will record these changes.
- App languages: Hebrew, Arabic AND English. he/ar are RTL, en is LTR.
  Translation files: app_he.arb, app_ar.arb, app_en.arb.
- (8.12.2026) The AI output will also include an optional `descriptionEn` (English UI falls
  back to `descriptionHe` when it is missing). To be recorded in PRD v1.2.
- (8.12.2026) Residents can EDIT and DELETE their own reports on S-7, only while the
  status is "received" (planned/fixed = locked). Editable: issue type and description only;
  photo and location are fixed (the 30 m merge depends on the location) - to fix them,
  delete and send a new report. Delete asks for confirmation and offers Undo.
  In the backend, edit/delete must update the merged issue in a Firestore transaction,
  and security rules allow it only for the owner while status == received.
  To be recorded in PRD v1.2.
- NO PAYMENT: the project stays on the free Firebase Spark plan. No billing account.
  Do not add anything that requires Blaze or a Google Cloud billing account:
  - Phone/SMS auth (needs Blaze) -> replaced by a free method (Google Sign-In and/or
    email + password; final choice pending).
  - Cloud Storage for Firebase (needs Blaze) -> photos stored another way
    (e.g. compressed image in Firestore; final choice pending).
  - Cloud Functions (needs Blaze) -> no server code; logic such as merging runs
    in the app with Firestore transactions.
  - Google Maps SDK / Routes API (need billing) -> flutter_map + OpenStreetMap,
    stop order computed on the device, navigation by opening Waze/Google Maps with url_launcher.
  - AI -> Firebase AI Logic with the Gemini Developer API free tier (works on Spark and
    keeps the API key out of the app).
  - Push notifications on status change need a server -> status updates live in the app
    through Firestore listeners (PRD US-3 fallback).
- The extra platform folders (linux, macos, web, windows) are kept on purpose. Do not delete them.
  Target platforms for the product are still Android and iOS.
- TODO (M6, iOS build): replace the default iOS app icon with the CityLens logo
  (assets/branding/app_icon.svg). The Android adaptive icon is already done.

## Tech stack (original PRD v1.1, see decisions above)
- Flutter / Dart, Android (8.0+) and iOS (15+) from one codebase.
- Firebase: Authentication (phone OTP), Cloud Firestore, Storage, Cloud Messaging.
- Multimodal AI model through a REST API, called via a backend proxy.
- Google Maps (map display) and Google Routes API (stop order, distance, ETA).
- On-device face / text detection for blurring.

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
