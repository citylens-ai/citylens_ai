# UI/UX Design Branch Rules — CityLens AI

> **Branch Scope:** `ui/redesign-theme-and-screens`  
> **Role:** UI/UX & Presentation Layer Only (Backend & Logic Integration Handled Separately)

## 1. Core Mandate
- Work **exclusively on UI/UX, visual layout, components, theme tokens, and animations**.
- Never alter backend logic, state management controllers, repositories, security rules, or hardware/AI pipelines.
- Wire buttons, tabs, sheets, and navigation using **local mock state and dummy callbacks** so the full visual flow and animations can be previewed interactively.
- Mark every future integration point clearly with:
  `// TODO(integration): connect to <ControllerOrServiceName>`

## 2. File & Folder Permissions

### Allowed to Create / Edit
- `lib/theme.dart` (Light & Dark Mode `ThemeData` and `AppColors`)
- `lib/widgets/**` (shared UI components)
- `lib/screens/**` (screen layouts and presentation widgets)
- `lib/ui_preview/**` (standalone UI sandbox route/harness for previewing screens and states)
- `assets/branding/**` (approved logo and soft UI assets)

### Strictly Read-Only (DO NOT MODIFY)
- `lib/data/**` (Firestore repositories & `firestore_mappers.dart`)
- `lib/logic/**` (priority scoring, route planner, filters, metrics)
- `lib/ai/**` (Gemini classification & prompts)
- `lib/media/**` (ML Kit face/plate blur & photo processor)
- `lib/priority/**` & `lib/location/**` (Overpass, Open-Meteo, geolocator)
- `lib/auth/**` (`AuthGate`, `route_access.dart`, auth repositories)
- `lib/report/**` & `lib/route/**` (existing `ChangeNotifier` controllers)
- `firestore.rules`, `firebase_options.dart`, `CLAUDE.md`, `docs/PRD.md`, and `test/**`

## 3. Visual Design System & Accessibility Invariants
- **Shape Language:** Soft, calm, modern, easy on the eye; zero sharp 90° corners (`16–24 px` radius on cards, photo capture/preview boxes, and bottom sheets; `1 px` soft borders; pill or `12–16 px` rounded buttons; one primary filled CTA per screen).
- **Light Mode Tokens:**
  - Canvas: `#FFF2F3` | Card/Input: `#FAF3F3` | Border: `#E8DCDF`
  - Primary Brand & Ink: `#133533` | Muted Text: `#4A5D5C`
  - Calm Accent: `#8AB5B2` (soft tint `#DDF0EE`)
  - AI / Urgent Accent: `#D67D53` (soft badge `#FBEAE2`, text `#6E3219`)
  - Subtle Accent: `#3D212E`
- **Dark Mode Tokens:**
  - Canvas: `#133533` | Card/Input: `#261C24` | Border: `#3B2B37`
  - Primary Text: `#FFF2F3` | Muted Text: `#CFC2C5`
  - Calm Accent: `#8AB5B2` (soft tint `#1F4A47`)
  - AI / Urgent Accent: `#D67D53` (soft badge `#4B2B1E`, text `#FFD7C2`)
  - Secondary Container / Active Accent: `#3D212E`
- **Accessibility & Localization:**
  - Touch targets `>= 48 px`; text contrast `>= 4.5:1`.
  - Support **Hebrew (default, RTL)**, **Arabic (RTL)**, and **English (LTR)** mirroring at **130% text scale** (`360×800` and `412×91
