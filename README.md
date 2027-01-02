# CityLens AI

CityLens AI helps a village maintenance department find, prioritize and fix
street problems: potholes, broken street lights, waste and broken sidewalks.
The **manager and the maintenance crew** are at the center. The manager sees
every open issue on one map and marks what is urgent. The crew gets a daily
route, with a line under each task that explains its priority, and closes a task
with an "after" photo. **Residents** are a second source of reports: one photo is
enough, and an AI model suggests the issue type, the severity and a short
description. Faces and license plates are blurred on the device before a photo is
saved or sent.

**Course:** "Smart Mobile App Development with AI", Kinneret College, 2026-27,
Semester A.
**Team:** Ali Tellawi and Adham Safadi.

## Sprint 01 features

| ID | Feature | Owner | Area | What it does | Feature PRD (Hebrew) | Status |
|---|---|---|---|---|---|---|
| SF-1 | Login, roles and saved language | Adham Safadi | A0 Platform | Email and password login, sign-up, password reset, a home screen per role, three languages | [md](docs/product/A0-platform/SF-1-login-roles-language.md) · [PDF](docs/product/A0-platform/SF-1-login-roles-language.pdf) | Done |
| SF-2 | Resident report with AI | Ali Tellawi | A2 Resident report | Up to three photos (camera or gallery), on-device blur, AI suggestion, location, send; "My reports" with live status | [md](docs/product/A2-smart-resident-report/SF-2-resident-report-ai.md) · [PDF](docs/product/A2-smart-resident-report/SF-2-resident-report-ai.pdf) | Done |
| SF-3 | Smart, explained priority | Ali Tellawi | A4 Smart shift | Priority score from severity, reporters, waiting time, nearby schools and other sensitive places, and expected rain, with a line that explains it | [md](docs/product/A4-smart-shift/SF-3-smart-priority.md) · [PDF](docs/product/A4-smart-shift/SF-3-smart-priority.pdf) | Done |
| SF-4 | Daily route from real data | Ali Tellawi | A4 Smart shift | Up to 15 tasks in driving order on a map, urgent ones first, navigation to a task | [md](docs/product/A4-smart-shift/SF-4-daily-route.md) · [PDF](docs/product/A4-smart-shift/SF-4-daily-route.pdf) | Done (the shift start screen, S-10, came later: SF-26) |
| SF-5 | Task details and closing | Adham Safadi | A4 Smart shift | Full details of one issue, and closing it with an "after" photo; a transparent ghost of the original photo helps take it from the same spot | [md](docs/product/A4-smart-shift/SF-5-task-close-ghost.md) · [PDF](docs/product/A4-smart-shift/SF-5-task-close-ghost.pdf) | Done |
| SF-6 | Ops room for the manager | Adham Safadi | A5 Ops room | Live map of all issues with filters, "urgent" marking, metrics | [md](docs/product/A5-ops-room/SF-6-ops-room.md) · [PDF](docs/product/A5-ops-room/SF-6-ops-room.pdf) | Done (FR-43 addition later) |

Not part of Sprint 01: drive mode (photos from the crew vehicle), see SF-12
below. The resident village map comes later.

## New after Sprint 01 (29.12.2026)

| ID | Feature | Owner | Area | What it does | Feature PRD (Hebrew) | Status |
|---|---|---|---|---|---|---|
| SF-7 | Personal area | Adham Safadi | A0 Platform | Shows the name, email and role of the account; the user can edit the name and change the password | [md](docs/product/A0-platform/SF-7-personal-area.md) · [PDF](docs/product/A0-platform/SF-7-personal-area.pdf) | Done; partly tested on a real phone |
| SF-9 | Automatic merge of duplicates | Ali Tellawi | A2 Resident report | A new report of the same type within 30 m of an open issue joins that issue, and the resident sees that it is already being handled | [md](docs/product/A2-smart-resident-report/SF-9-duplicate-merge.md) · [PDF](docs/product/A2-smart-resident-report/SF-9-duplicate-merge.pdf) | Done; partly tested on a real phone |
| SF-10 | Appearance: light, dark or follow the phone | Ali Tellawi | A0 Platform | The user chooses the appearance in the side menu; new colors, logo and layout | [md](docs/product/A0-platform/SF-10-app-appearance.md) · [PDF](docs/product/A0-platform/SF-10-app-appearance.pdf) | Done; partly tested on a real phone |
| SF-11 | Automatic sign-out | Ali Tellawi | A0 Platform | An account that was not used for 14 days is signed out on the device | [md](docs/product/A0-platform/SF-11-auto-sign-out.md) · [PDF](docs/product/A0-platform/SF-11-auto-sign-out.pdf) | Done; partly tested on a real phone |
| SF-12 | Photos from the vehicle and review of the findings | Ali Tellawi | A1 Drive mode | "Capture now" while the vehicle is standing, blur on the device, AI findings that a worker approves or rejects, at most 150 photos a day | [md](docs/product/A1-drive-mode/SF-12-drive-capture.md) | In development, not submitted yet; off by default (`--dart-define=DRIVE_MODE=true`) until the plate blur is checked on a real car |
| SF-13 | Automatic photos during a drive | Ali Tellawi | A1 Drive mode | One photo every 50 m of real progress and at least 7 seconds apart; ignores GPS jumps; stops when the app is not in front | [md](docs/product/A1-drive-mode/SF-13-auto-capture.md) | In development, not submitted yet; off by default like SF-12 |
| SF-14 | Correct a finding, and keep findings on the phone | Ali Tellawi | A1 Drive mode | Correct the type and severity before approving; unreviewed photos wait on the phone (blurred only, not in backups) for 7 days; a warning before logging out deletes them | [md](docs/product/A1-drive-mode/SF-14-findings-edit.md) | In development, not submitted yet; off by default like SF-12 |
| SF-19 | Edit a sent report | Ali Tellawi | A2 Smart resident report | Correct the text, and the type while nobody else reported the issue, only while it is "received"; no deleting yet | [md](docs/product/A2-smart-resident-report/SF-19-edit-report.md) | In development, not submitted yet; security rules deployed on 1.1.2027 |
| SF-22 | Village map | Ali Tellawi | A3 Smart village map | Residents see the open issues on a map, count themselves with "I see it too", and compare photos before and after a repair of the last 7 days | [md](docs/product/A3-smart-village-map/SF-22-village-map.md) | In development, not submitted yet; security rules deployed on 1.1.2027 |
| SF-23 | Message when a report changes | Ali Tellawi | A2 Smart resident report | A message inside the app when an issue of the resident is planned or fixed, once per change, with a button that opens the report | [md](docs/product/A2-smart-resident-report/SF-23-status-message.md) | In development, not submitted yet |
| SF-15 | Coverage map | Ali Tellawi | A1 Drive mode | The manager sees on the map of the ops room which areas a drive scanned in the last 7 days, 8 to 14 days ago, or longer ago; only the time of each area is saved | [md](docs/product/A1-drive-mode/SF-15-coverage-map.md) | In development, not submitted yet; its rules deployed on 1.1.2027; recording is off in normal builds |
| SF-24 | AI check of the repair | Ali Tellawi | A4 Smart shift | Before a task is closed the AI compares the original photo with the "after" photo; when it does not see the repair the crew goes back or closes anyway with a reason, and staff see the result | [md](docs/product/A4-smart-shift/SF-24-repair-check.md) | In development, not submitted yet; its rule deployed on 1.1.2027 |
| SF-8 | Problems with a task | Adham Safadi | A4 Smart shift | A worker says why a task can't be done now, with an optional photo; it leaves the route until the manager sends it back, postpones it, or closes it without a repair | [md](docs/product/A4-smart-shift/SF-8-task-problems.md) | In development, not submitted yet; its security rules deployed on 1.1.2027 |
| SF-25 | Delete my account | Adham Safadi | A0 Platform | A resident deletes the account, the own texts and everything on the phone; the issues and blurred photos stay for the village | [md](docs/product/A0-platform/SF-25-delete-account.md) | In development, not submitted yet; its security rules deployed on 1.1.2027 |
| SF-26 | Shift opening | Adham Safadi | A4 Smart shift | Before leaving, a worker sees the tasks, the distance, the time and an estimated list of materials, and starts a shift; the shift is kept only on the phone | [md](docs/product/A4-smart-shift/SF-26-shift-start.md) | In development, not submitted yet; automatic tests only, not checked on a phone |
| SF-27 | Metrics for a period | Adham Safadi | A5 Ops room | The manager chooses dates and sees how many issues were opened and fixed, the average response time, and how many were closed without a repair | [md](docs/product/A5-ops-room/SF-27-period-metrics.md) | In development, not submitted yet; automatic tests only, not checked on a phone |
| SF-17 | Status and tasks in the ops room | Ali Tellawi | A5 Ops room | A tab with not yet planned, planned and recently fixed issues; the manager plans an issue or takes it back; a chart of the last 7 days | [md](docs/product/A5-ops-room/SF-17-ops-status.md) | In development, not submitted yet; its security rule deployed on 1.1.2027 |
| SF-20 | Staff sign-in with a fixed code | Ali Tellawi | A0 Platform | A worker signs in with a personal code or an email; advice to change the first password; the code keeps working after an email change | [md](docs/product/A0-platform/SF-20-staff-code-sign-in.md) | In development, not submitted yet; its security rules deployed on 1.1.2027 |
| SF-21 | The manager adds and removes workers | Ali Tellawi | A0 Platform | A list of the workers; adding one creates the account, the code and a first password; removing one switches the access off at the server | [md](docs/product/A0-platform/SF-21-manage-workers.md) | In development, not submitted yet; its security rules deployed on 1.1.2027 |

What was tested on a phone, and what was not, is in section 12 of each document.

## Screenshots

Taken on 15.12.2026 from the running app, with test data. They show the look
before SF-10.

| Resident: report with an AI suggestion (S-6) | Resident: my reports with status (S-7) |
|---|---|
| <img src="docs/screenshots/sprint01_S-6_ai_suggestion.png" width="240" alt="New report with a pothole photo and the AI suggestion"> | <img src="docs/screenshots/sprint01_S-7_my_reports.png" width="240" alt="List of my reports with the status of each one"> |

| Crew: daily route (S-2) | Crew: priority lines, with a nearby school (S-2) | Crew: task details (S-5) |
|---|---|---|
| <img src="docs/screenshots/sprint01_S-2_daily_route_map.png" width="240" alt="Daily route with a map, totals and priority lines"> | <img src="docs/screenshots/sprint01_S-2_priority_lines.png" width="240" alt="Tasks with lines that explain their priority"> | <img src="docs/screenshots/sprint01_S-5_task_details.png" width="240" alt="Task details with the priority line and the photo"> |

| Manager: live map (S-8) | Manager: metrics (S-8) |
|---|---|
| <img src="docs/screenshots/sprint01_S-8_live_map.png" width="240" alt="Ops room map with all open issues and filters"> | <img src="docs/screenshots/sprint01_S-8_metrics.png" width="240" alt="Ops room metrics"> |

The current images in [docs/screenshots](docs/screenshots) start with `sprint01_`.
Most of the older, numbered ones show the early UI prototype.

## How to run

### Option A: install the APK (easiest)

1. On a phone with Android 9 or newer, download one APK from the
   [v0.2-week1 release](https://github.com/citylens-ai/citylens_ai/releases/tag/v0.2-week1). If there are several files
   and you are not sure, take the **universal** one: it works on every Android
   phone. The older version is in the
   [Sprint 01 release](https://github.com/citylens-ai/citylens_ai/releases/tag/v0.1-sprint01).
2. Open the file and allow installing from this source when Android asks. If you
   see "App not installed", uninstall any older CityLens AI and try the universal
   APK.
3. Tap "אין לך חשבון? הרשמה" (No account? Sign up) and create an account. Every
   new account is a **resident**.
4. Allow the camera and the location when the app asks.

To see the crew and manager screens, use the test accounts in our Moodle
submission. They are not in this repository.

### Option B: run from source

Requirements: Flutter 3.50 or newer (Dart 3.14) and an Android device or emulator.

```
git clone https://github.com/citylens-ai/citylens_ai.git
cd citylens_ai
flutter pub get
flutter run
```

No extra setup is needed: the app is already connected to our Firebase project.
`lib/firebase_options.dart` and `android/app/google-services.json` are in the
repository on purpose. They identify the Firebase project and are not secrets;
access to the data is protected by login and by the Firestore security rules.
Real secrets (service account keys, `.env` files, signing keys) are never
committed.

iOS is a target platform, but building it needs a Mac. It is planned for
milestone M6 and has not been tested yet.

### Checks

```
flutter analyze
flutter test
```

The tests use fakes for Firebase, the camera, the AI and the location, so they
run without a network.

## How it works

| Part | Technology |
|---|---|
| App | Flutter and Dart; Hebrew (default), Arabic and English, right-to-left and left-to-right |
| Login and data | Firebase Authentication and Cloud Firestore. Compressed photos are stored in Firestore too |
| AI classification | Gemini through Firebase AI Logic. There is no Gemini key in the code, and only signed-in users get an answer |
| Privacy | Google ML Kit on the device finds faces and license plates, and the app blurs them. If this step fails, the photo is not saved or sent |
| Maps | OpenStreetMap with flutter_map |
| Priority | A fixed formula on the device, not AI. Sensitive places come from OpenStreetMap through the Overpass API, and the rain forecast from Open-Meteo. If a service fails, its boost is 0 and the route still works |
| Daily route | Stop order is computed on the device (nearest neighbour, then 2-opt) |

Everything runs on free plans: Firebase Spark, with no billing account.

### Roles

| Role | Screens |
|---|---|
| Resident | S-6 New report, S-7 My reports |
| Crew | S-2 Daily route, S-5 Task details |
| Manager | S-8 Ops room, and everything the crew can open |
| Every role | S-12 Personal area, from the side menu |

The role is saved in the account (`users/{uid}.role` in Firestore) and decides
the home screen. Crew and manager roles are given only in the Firebase console;
the app can never raise its own role. The permissions are enforced in
[firestore.rules](firestore.rules).

### Code structure

```
lib/
  main.dart, app.dart, routes.dart, theme.dart
                      start of the app, the screens and all the colors
  auth/               the signed-in user, for the whole app
  data/               issues in Firestore, app services
  features/           one folder per feature: its screens and its logic
    appearance/         light, dark or follow the phone (SF-10)
    auth/               choice of role, login, sign-up, route access (SF-1)
    close_task/         task details, "after" photo, closing (SF-5)
    daily_route/        the crew's daily route (SF-4)
    google_sign_in/     sign in with Google, off by default (SF-18)
    ops_room/           ops room: map, status and tasks, metrics (SF-6, SF-17)
    drive_mode/         photos from the vehicle and review of the findings, off by default (SF-12)
    staff/              worker codes, list of workers, adding a worker (SF-20, SF-21)
    priority/           sensitive places and rain forecast (SF-3)
    profile/            personal area (SF-7)
    report/             new report, AI classification, merge, my reports (SF-2, SF-9)
    session/            automatic sign-out (SF-11)
    task_problems/      a task that can't be done now, and the manager's decision (SF-8)
    delete_account/     a resident deletes the account (SF-25)
  firebase/           connection to Firebase or to the local emulators
  l10n/               translations (.arb) and generated code
  location/           device location and the village area
  logic/              priority score and distances
  media/              photo processing: face and plate blur, compression
  models/             Issue, Photo and Detection
  widgets/            shared widgets
test/                 unit and widget tests
integration_test/     tests that run on an Android emulator
tool/emulator/        Firebase emulators: start, seed, security rule checks
```

## Documents

The documents are in Hebrew.

- Main PRD: [docs/PRD.md](docs/PRD.md) · [PDF](docs/PRD.pdf)
- Product areas and feature docs: [docs/product/README.md](docs/product/README.md)

## Known limits

- **Village:** the pilot village is not chosen yet. The map center and the depot
  are a temporary point near Kinneret College, and sensitive places are loaded
  only for that area.
- **Blur:** a face that is partly outside the photo can be missed. So can a plate
  that is small, far away, at a sharp angle or not Israeli. Plate blurring is not
  yet confirmed on real cars.
- **Start screen:** on Android older than 12, when the app is dark and the phone is
  light, a light screen shows for about 0.6 seconds at start.
- **AI quota:** the free daily Gemini quota is shared by all users. When it runs
  out, the resident chooses the issue type by hand and can still send the report.
- **App Check** is in the app but not enforced yet. Full enforcement is planned
  for milestone M6.
- **Route:** distance and time are estimates from straight-line distance, not from
  real roads.

## Credits and licenses

- Map data © [OpenStreetMap](https://www.openstreetmap.org/copyright) contributors,
  under the ODbL. Sensitive places are read through the
  [Overpass API](https://overpass-api.de).
- Weather data by [Open-Meteo.com](https://open-meteo.com/), under CC BY 4.0.
- Face detection and text recognition by [Google ML Kit](https://developers.google.com/ml-kit),
  under the [ML Kit terms](https://developers.google.com/ml-kit/terms).
