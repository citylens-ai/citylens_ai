# Local Firebase emulators (Auth + Firestore)

Team decision (PRD 1.5, unreleased): until Sprint 01 is graded, new data structures, security rules and the
duplicate merge (FR-9) are tested **only** on the local emulators, never on the real project `citylens-338cc`.

## How the real project is protected

- The emulators run with the project ID `demo-citylens`. Firebase reserves the `demo-` prefix for projects that do not
  exist in the cloud, so a request that misses the emulator has no real data to reach.
- Emulator mode is a compile-time flag. It works only in **debug** builds; release and profile builds ignore it.
- In emulator mode the app uses a separate, named Firebase app. The default app cannot be reused: on Android it is created
  from `google-services.json` before any Dart code runs, and a different project ID passed to it is silently ignored.
- Only `lib/firebase/default_firebase.dart` may touch the default app, and in emulator mode it throws.
  `test/firebase_isolation_test.dart` fails if another file goes around it.
- All emulators listen on `127.0.0.1` only.

Never run `firebase deploy` for this work.

## Prerequisites

- Firebase CLI (`firebase --version`; tested with 15.38.1).
- Java 21 or newer (`java -version`), needed by the Firestore emulator.
- The first start downloads the emulators (about 140 MB). No Firebase login is needed.

Run every command from the repo root, in PowerShell.

## 1. Start the emulators

```powershell
powershell -ExecutionPolicy Bypass -File tool/emulator/start.ps1
```

Wait for "All emulators ready", keep the window open, and stop with Ctrl+C. The Emulator UI is at
<http://127.0.0.1:4000>. Always use this script: a plain `firebase emulators:start` uses the real project ID.

Every start is empty. Add `-Persist` to keep the data between runs, in `.emulator-data/` (git-ignored). It is saved only
on a clean stop (Ctrl+C).

## 2. Seed the test data

In a second window:

```powershell
dart run tool/emulator/seed.dart
```

It first **deletes everything** in the emulators, then adds the data below. It refuses to run unless the emulators run on
this computer with `demo-citylens`.

| Account | Role |
|---|---|
| `resident@example.com` | resident |
| `crew@example.com` | crew |
| `manager@example.com` | manager |

The password of all three is `seedPassword` in `tool/emulator/seed_data.dart`. The accounts exist only in the emulator.

Issues for FR-9 (same type, open issue, up to 30 m), measured from `seed-dup-base`:

| Issue | Distance | Merge by FR-9? |
|---|---|---|
| `seed-dup-near` | 12 m | yes |
| `seed-dup-inside` | 29.5 m | yes, just inside |
| `seed-dup-outside` | 30.5 m | no, just outside |
| `seed-dup-other-type` | 8 m | no, another type |
| `seed-dup-fixed` | 6 m | no, already fixed |

The merge itself is not implemented yet, so these are separate issues. There are also a planned street light and an urgent
sidewalk.

> **The seed bypasses the security rules.** It writes as an administrator, because the app itself cannot create crew or
> manager accounts or old issues. Seeding successfully says nothing about the rules; use the next step for that.

## 3. Check the security rules

The emulator loads our `firestore.rules`, and reloads it when the file changes. After seeding:

```powershell
dart run tool/emulator/check_rules.dart
```

It signs in as the seeded users (not as administrator), tries operations that must be allowed and operations that must be
denied, and compares the rules loaded in the emulator with the file. It adds one report; seed again to remove it.

## 4. Run the app

**Before the first emulator-mode run, clear the app's data on the Android emulator.** The default Firebase app still
exists in the background, and the SDK could refresh a real login that was saved there. Clear only the Android emulator,
never a physical phone: a phone may hold your real session and unsent reports. `adb` is in
`%LOCALAPPDATA%\Android\Sdk\platform-tools`; `adb devices` lists the emulator as `emulator-5554`.

```powershell
adb -s emulator-5554 shell pm clear com.citylensai.app
```

"Failed" here means that the app is not installed yet, so there is nothing to clear. Then, on the Android emulator:

```powershell
flutter run -d emulator-5554 --dart-define=USE_FIREBASE_EMULATOR=true
```

On a physical phone (USB). This replaces the installed app with a debug build, so use a phone with no real login:

```powershell
adb -d reverse tcp:9099 tcp:9099
```

```powershell
adb -d reverse tcp:8080 tcp:8080
```

```powershell
flutter run --dart-define=USE_FIREBASE_EMULATOR=true --dart-define=FIREBASE_EMULATOR_HOST=127.0.0.1
```

A ribbon with "EMULATOR" in the bottom corner shows that you are in emulator mode. No ribbon: you are on the real project.

What is different in emulator mode:

- **AI:** Firebase AI Logic has no emulator. Every photo gets the same answer (pothole, severity 3), and its descriptions
  start with `[EMULATOR - FAKE AI]`.
- **App Check** is not activated.
- **Firestore** keeps no local copy on disk, so data of an earlier run does not come back. Reports waiting to be sent are
  lost when the app closes; test offline behaviour without emulator mode.
- The map, Overpass and Open-Meteo are still the real public services (read only).

To go back to the real project, run the app without the flags.

## 5. Reset

Delete everything and seed again:

```powershell
dart run tool/emulator/seed.dart
```

Only delete:

```powershell
dart run tool/emulator/seed.dart --reset
```

To forget data saved with `-Persist`, stop the emulators and delete the folder `.emulator-data`.

## Troubleshooting

| Problem | What to do |
|---|---|
| The app stays on the start screen; the log says "No Firebase emulator at ..." | Start the emulators, then the app again. On a phone, run both `adb reverse` commands (again after every reconnect). |
| "Port ... is not open" when starting | Another program, or an earlier run, uses the port. Close it. Do not change the ports: they are fixed in the app too. |
| The seed says "REFUSED" | The emulators were started without the script. Stop them and use `start.ps1`. |
| Login fails with a seeded account | The emulators were restarted and are empty. Seed again. |
| The app is signed in, but as an account that no longer exists | Sign out in the app, or clear its data on the Android emulator (step 4). |
| "Cleartext HTTP traffic not permitted" | Only a debug build on `10.0.2.2` or `127.0.0.1` may use HTTP. |

Not tested on iOS (we have no Mac).
