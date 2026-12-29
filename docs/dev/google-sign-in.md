# Google sign-in (SF-18): what is missing, and how to turn it on

The code is finished, but Google sign-in is **off**. This page lists what the Firebase console and the repo still need.
Requirements: FR-71 and FR-72 in `docs/PRD.md`; feature doc: `docs/product/A0-platform/SF-18-google-sign-in.md`.

## The build flag

```powershell
flutter build apk --release --dart-define=GOOGLE_SIGN_IN=true
```

- Without the flag (the default) there is no Google button on S-1 and no "connect Google" on S-12. Everything else works,
  including email verification.
- It works only on Android. The iPhone needs its own setup (M6).
- The flag is `googleSignInFlag` in `lib/features/google_sign_in/google_accounts.dart`.

Do not give anyone an APK with the flag before all the steps below are done.

## What is missing today

| Missing | Where | Notes |
|---|---|---|
| SHA-1 of both computers | Firebase console, Project settings, the Android app | The release APK is signed with the debug key of the computer that builds it, so each computer has its own fingerprint |
| The Google provider | Firebase console, Authentication, Sign-in method | Off. Also creates the web OAuth client |
| New `google-services.json` | `android/app/` | Today's file has an empty `oauth_client` list. The plugin reads the web client ID from it, so there is no ID in the code |
| iOS setup | Xcode project | M6 |

## The order

1. Release a version with email verification, **without** the flag.
2. Every crew member and manager verifies their email on S-12. Otherwise their first Google sign-in with the same address
   removes their password: Firebase does this for an unverified account.
3. Add the SHA-1 of both computers in the console. Each student runs this and copies the `SHA1` line of `Variant: debug`:

   ```powershell
   cd android; .\gradlew signingReport; cd ..
   ```

4. Turn on the Google provider. Check in the authentication settings that one email address cannot have several accounts
   (the default).
5. Download the new `google-services.json` and replace the old one. It must contain an `oauth_client` entry with
   `"client_type": 3` (the web client) and one with `"client_type": 1` for each fingerprint.
6. Build with the flag and test on a real phone, with an APK from each computer. Only then share it.

Step 4 comes before step 5 because the OAuth details are in the file only after the provider is on
([Firebase guide](https://firebase.google.com/docs/auth/android/google-signin)). If the web client is missing, add a web app
to the project and download the file again ([google_sign_in_android](https://pub.dev/packages/google_sign_in_android)).

`google-services.json` is in the public repo on purpose (see README). It identifies the project and holds no secret. Never
commit a keystore or an OAuth **client secret**.

## When it does not work

- **"Google sign-in was not completed" although an account was picked:** usually a wrong or missing fingerprint. Android
  reports it as "canceled". Run `adb logcat` and look for `Google sign-in:`; the line contains no token.
- **"Google cannot be used on this device":** no Google Play services, or no web client in `google-services.json`.

## Testing without Google

With `USE_FIREBASE_EMULATOR=true` a small list of fake accounts replaces the Google window. See
`docs/dev/firebase-emulator.md`, step 5.
