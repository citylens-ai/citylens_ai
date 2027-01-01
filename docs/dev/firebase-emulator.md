# Local Firebase emulators (Auth + Firestore)

Team decision of 22.12.2026 (PRD 1.5, unreleased): new security rules are published to the real project
`citylens-338cc` only after they pass the tests on these local emulators and the other teammate's review, with a backup
of the previous rules. They must keep the Sprint 01 APK working.

## How the real project is protected

- The emulators run with the project ID `demo-citylens`. Firebase reserves the `demo-` prefix for projects that do not
  exist in the cloud, so a request that misses the emulator has no real data to reach.
- Emulator mode is a compile-time flag that works only in **debug** builds. A release or profile build with the flag stops
  at startup with a message, before it connects to Firebase, so it can never use the real project by mistake.
- In emulator mode the app uses a separate, named Firebase app. The default app cannot be reused: on Android it is created
  from `google-services.json` before any Dart code runs, and a different project ID passed to it is silently ignored.
- Only `lib/firebase/default_firebase.dart` may touch the default app, and in emulator mode it throws.
  `test/firebase_isolation_test.dart` fails if another file goes around it, also with the short form `?? .instance`.
- All emulators listen on `127.0.0.1` only.

Never run `firebase deploy` for this work.

## Prerequisites

- Firebase CLI (`firebase --version`; tested with 15.38.1).
- Java (`java -version`), needed by the Firestore emulator. The version depends on the Firebase CLI:

  | firebase-tools | Java |
  |---|---|
  | 15.38.1 | 21 or newer |
  | 16.0.1 | 25 or newer |

- The first start downloads the emulators (about 140 MB). No Firebase login is needed.

Run every command from the repo root, in PowerShell.

### Java from Android Studio, for one terminal only

If `java` is missing or too old, use the Java that comes with Android Studio. These lines change only the current terminal
window; close it and everything is as before. If Android Studio is installed elsewhere, `flutter doctor -v` shows the path
in the line "Java binary at" (without `\bin\java`).

```powershell
$env:JAVA_HOME = "$env:ProgramFiles\Android\Android Studio\jbr"
```

```powershell
$env:Path = "$env:JAVA_HOME\bin;$env:Path"
```

```powershell
java -version
```

Compare the version with the table above, then start the emulators in the **same** window.

### adb and emulator, for one terminal only

`adb` and `emulator` are part of the Android SDK and are often not on PATH. The SDK can be in different places, so read its
location from `android/local.properties`, which Flutter writes on the first build (`flutter doctor -v` also shows it, in
the line "Android SDK at"):

```powershell
$sdk = (Select-String -Path android/local.properties -Pattern '^sdk\.dir=(.+)$').Matches[0].Groups[1].Value -replace '\\(.)', '$1'
```

```powershell
$env:Path = "$sdk\platform-tools;$sdk\emulator;$env:Path"
```

```powershell
adb devices
```

## 1. Start the emulators

```powershell
powershell -ExecutionPolicy Bypass -File tool/emulator/start.ps1
```

Wait for "All emulators ready", keep the window open, and stop with Ctrl+C. The Emulator UI is at
<http://127.0.0.1:4000>. Always use this script: a plain `firebase emulators:start` uses the real project ID.

Every start is empty. Add `-Persist` to keep the data between runs, in `.emulator-data/` (git-ignored). It is saved only
on a clean stop (Ctrl+C).

Use a normal terminal (Windows Terminal, or the terminal of VS Code or Android Studio). Inside Claude Code's own shell, Java
may fail with "Unable to establish loopback connection".

## 2. Seed the test data

In a second window:

```powershell
dart run tool/emulator/seed.dart
```

It first **deletes everything** in the emulators, then adds the data below. It refuses to run unless the emulators run on
this computer with `demo-citylens`.

| Account | Role |
|---|---|
| `resident@example.com` | resident; sent all the seeded reports |
| `resident2@example.com` | resident without reports, to join an issue of the first one |
| `crew@example.com` | crew |
| `manager@example.com` | manager |

The password of all four is `seedPassword` in `tool/emulator/seed_data.dart`. The accounts exist only in the emulator.

Issues for FR-9 (same type, open issue, up to 30 m), measured from `seed-dup-base`:

| Issue | Distance | Merge by FR-9? |
|---|---|---|
| `seed-dup-near` | 12 m | yes |
| `seed-dup-inside` | 29.5 m | yes, just inside |
| `seed-dup-outside` | 30.5 m | no, just outside |
| `seed-dup-other-type` | 8 m | no, another type |
| `seed-dup-fixed` | 6 m | no, already fixed |

The seed writes them directly, not through the app, so they stay separate issues. There are also a planned street light and an urgent
sidewalk.

> **The seed bypasses the security rules.** It writes as an administrator, because the app itself cannot create crew or
> manager accounts or old issues. Seeding successfully says nothing about the rules; use the next step for that.

## 3. Check the security rules

The emulator loads our `firestore.rules`, and reloads it when the file changes. After seeding:

```powershell
dart run tool/emulator/check_rules.dart
```

It signs in as the seeded users (not as administrator), tries operations that must be allowed and operations that must be
denied, and compares the rules loaded in the emulator with the file.

**Then run the seed again.** The check leaves a test report behind (a pothole at the same place as `seed-dup-base`), which
would disturb tests of FR-9:

```powershell
dart run tool/emulator/seed.dart
```

### Rules for the duplicate merge (SF-9)

`firestore.rules` has the SF-9 parts, so an app with SF-9 works on the emulator without loading other rules.

Two more tools **delete all data** of the demo project, and load `firestore.rules` again when they end:

```powershell
dart run tool/emulator/check_merge_rules.dart
```

```powershell
dart run tool/emulator/merge_race.dart emulator-5554
```

The first one checks what the rules allow and block. The second one sends reports at the same moment from an Android
emulator and takes six to ten minutes. Both use `firestore.rules`. To test a draft, add its path at the end of the command.

### Rules for the "planned" status (SF-17)

After seeding:

```powershell
dart run tool/emulator/check_status_rules.dart
```

It checks who may change `received` to `planned` and back, that no other field or status can change with it, and that a
planned issue can still be closed. It creates its own issues and deletes them at the end.

### Rules for editing a report (SF-19)

After seeding:

```powershell
dart run tool/emulator/check_edit_rules.dart
```

It checks who may change the text and the type of a sent report, and when. It creates its own documents and deletes them at
the end.

### Rules for the village map (SF-22)

After seeding:

```powershell
dart run tool/emulator/check_village_map_rules.dart
```

It checks who may count as one more reporter with "I see it too", and that residents may open only the two photos of an
issue that was fixed in the last 7 days. It creates its own documents and deletes them at the end.

Residents who tap at the same moment, with the app's own code on an Android emulator. It **deletes all data** of the demo
project:

```powershell
dart run tool/emulator/merge_race.dart emulator-5554 firestore.rules integration_test/seen_issue_test.dart
```

### Rules for deleting an account (SF-25)

After seeding:

```powershell
dart run tool/emulator/check_delete_rules.dart
```

It makes its own accounts. It checks that only a resident deletes the own account, and that the texts and the "I see it too"
list can be cleared only after that.

### Rules for problems with a task (SF-8)

After seeding:

```powershell
dart run tool/emulator/check_problem_rules.dart
```

It checks who may report a problem, its photo, the decisions of the manager, and that an issue is closed without a repair
only after a reported problem. It creates its own issue and deletes it at the end.

### Rules for the coverage map (SF-15)

After seeding:

```powershell
dart run tool/emulator/check_coverage_rules.dart
```

It checks that only active staff save an area, only with the time of the server and nothing else, and that only a manager
reads them. It deletes its own areas at the end.

Saving with the app's own code on an Android emulator, also without a connection. It **deletes all data** of the demo
project:

```powershell
dart run tool/emulator/merge_race.dart emulator-5554 firestore.rules integration_test/coverage_test.dart
```

Trying a whole drive in the app: the camera of the Android emulator can be the **real webcam of your computer**. Cover it, or
choose "Emulated" for the back camera of the virtual device, before you start a drive.

### Rules for the AI check of the repair (SF-24)

After seeding:

```powershell
dart run tool/emulator/check_repair_rules.dart
```

It checks that a closure may hold the answer of the AI, with a reason exactly when it was not "fixed", that closures without
an answer (v0.1 and v0.2) are still accepted, and that residents cannot read it. It deletes its own documents at the end.

In the app the fake AI answers in turn: not fixed, unsure, fixed, no answer.

### Rules for staff accounts (SF-20, SF-21)

After seeding:

```powershell
dart run tool/emulator/check_staff_rules.dart
```

It checks who may add, read and switch off a worker, that nobody can give a role, that the codes can never be listed, and
that a worker who was switched off is refused, also after a password reset. It opens the links of the Auth emulator by
itself. Seed again afterwards: the accounts it made stay.

Adding a worker with the app's own code, on an Android emulator, with the rules of v0.2-week1 and with the new ones:

```powershell
dart run tool/emulator/staff_create.dart emulator-5554
```

It **deletes all data** of the demo project. It checks that a refused save is never shown as a success.

## 4. Start an Android emulator

List the devices you have, then start one by its id:

```powershell
flutter emulators
```

```powershell
flutter emulators --launch Pixel_10_Pro
```

No device in the list: create one in Android Studio, Device Manager.

**Use a device whose back camera is simulated, not the webcam.** A webcam takes real photos of you and your room. In Android
Studio: Device Manager > Edit > Additional settings > Camera > Back: **VirtualScene** or **Emulated**, not Webcam0. To force
it for one start, without changing the device:

```powershell
emulator -avd Pixel_10_Pro -camera-back emulated
```

## 5. Run the app

**Before the first emulator-mode run, clear the app's data on the Android emulator.** The default Firebase app still
exists in the background, and the SDK could refresh a real login that was saved there. Clear only the Android emulator,
never a physical phone: a phone may hold your real session and unsent reports. `adb devices` lists the emulator, usually as
`emulator-5554` (if `adb` is not found, see Prerequisites).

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

**Location.** The app asks for the location permission. After that, Google may ask to turn on "Location Accuracy". You can
decline ("No thanks"): the daily route then starts from the depot, and in a new report you choose the place on the map.

What is different in emulator mode:

- **AI:** Firebase AI Logic has no emulator. Every photo gets the same answer (pothole, severity 3), and its descriptions
  start with `[EMULATOR - FAKE AI]`.
- **App Check** is not activated, so the log shows the warning "No AppCheckProvider installed". This is expected.
- **Firestore** keeps no local copy on disk, so data of an earlier run does not come back. Reports waiting in its
  queue are lost when the app closes, so in this mode the app keeps its own copy of a report until the server confirms it
  (SF-9). A task closed offline is lost.
- The map, Overpass and Open-Meteo are still the real public services (read only).

**Automatic sign-out (FR-65).** To test it without waiting 14 days, add `--dart-define=SESSION_TEST_SECONDS=40`. It works only
together with `USE_FIREBASE_EMULATOR=true`; every other build ignores it.

**Google sign-in (SF-18).** Add `--dart-define=GOOGLE_SIGN_IN=true`. A list of fake accounts opens instead of the Google window:
a new account, the seeded resident and crew accounts, and "No Google Play services". Seeded accounts are not verified, so a
Google sign-in removes their password, as Firebase does; seed again to get it back. Emails are not sent: open a verification
link from the log of the Auth emulator. More: `docs/dev/google-sign-in.md`.

To go back to the real project, run the app without the flags.

## 6. Reset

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
| "USE_FIREBASE_EMULATOR=true works only in debug builds" on the screen | The app was built with `--release` or `--profile` and the flag. Remove one of them. |
| "Unable to establish loopback connection" when starting | Start the emulators from a normal terminal, not from Claude Code's shell. |
| The Firebase CLI says that the Java version is not supported | See "Java from Android Studio" in Prerequisites. |
| `adb` or `emulator` is not recognized | See "adb and emulator" in Prerequisites. |
| "Port ... is not open" when starting | Another program, or an earlier run, uses the port. Close it. Do not change the ports: they are fixed in the app too. |
| The seed says "REFUSED" | The emulators were started without the script. Stop them and use `start.ps1`. |
| Login fails with a seeded account | The emulators were restarted and are empty. Seed again. |
| The app is signed in, but as an account that no longer exists | Sign out in the app, or clear its data on the Android emulator (step 5). |
| "Cleartext HTTP traffic not permitted" | Only a debug build on `10.0.2.2` or `127.0.0.1` may use HTTP. |

Not tested on iOS (we have no Mac).
