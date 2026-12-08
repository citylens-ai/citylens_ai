# CityLens AI

CityLens AI turns the village maintenance crew into a "moving sensor". A phone in
the crew vehicle takes a photo every 50 m, and a multimodal AI model classifies
each photo (issue type, severity, short description). Residents can also report
an issue with one photo. Reports of the same issue nearby are merged, every open
issue gets a priority score, and the most urgent ones form the crew's daily
route. Faces and license plates are blurred on the device before a photo is
saved or sent.

## Team

- Adham Safadi kinneret
- Ali Tlawi

Course: "Smart Mobile App Development with AI", Kinneret College,
2026-27, Semester A.

## Current status

UI prototype of all eight screens (S-1 to S-8) with mock data:

| Screen | Role |
|---|---|
| S-1 Login and language | everyone |
| S-2 Daily route, S-3 Drive mode, S-4 Detections review, S-5 Task details | crew |
| S-6 New report, S-7 My reports | resident |
| S-8 Dashboard | manager |

- No backend yet: no Firebase, no real login, no AI, no camera, no GPS, no maps.
  Buttons that need a backend show a short message.
- Languages: Hebrew and Arabic (both right-to-left). English is planned.
- The login screen has a temporary "Demo: enter as" section to open each
  role's home screen.

## How to run

Requirements: Flutter 3.50 or newer.

```
flutter pub get
flutter run
```

Checks:

```
flutter analyze
flutter test
```

## Folder structure of `lib/`

```
lib/
  main.dart               runApp only
  app.dart                MaterialApp: theme, routes, localization
  routes.dart             route name constants (AppRoutes)
  theme.dart              the app theme (ThemeData)
  locale_controller.dart  current app language
  l10n/                   translations (.arb) and generated AppLocalizations
  data/mock_data.dart     fake issues, reports and detections
  models/                 Issue, Report, Detection, UserRole
  screens/                one file per screen (S-1 to S-8)
  widgets/                shared widgets (drawer, cards, chips, placeholders)
```

Wireframes of the screens: [docs/wireframes.png](docs/wireframes.png).
