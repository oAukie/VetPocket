# VetPocket

**VetPocket** is a warm, offline-first Android app for tracking your pets' **medicines**, **dose history**, **vet visits**, and **emergency safety info** — distributed directly as a sideloadable APK (no app store or account required).

## Current Version: `v0.1.0-beta`

See [ROADMAP.md](ROADMAP.md) for the full `0.1.0-beta → 0.1.1 → 0.1.2 → 0.1.3 → 0.1.4 → 0.1.5 → 0.2.0` plan, and [CHANGELOG.md](CHANGELOG.md) for release notes.

## Key Features in v0.1.0-beta
- **Guided Onboarding Tutorial** — Informative 5-slide intro explaining daily checklists, vet visits, safety alerts, and offline privacy. Replay anytime from Settings.
- **Multi-Pet & All Species** — Track dogs, cats, birds, reptiles, small pets, fish, horses, and more with color tags, age calculation, weight, and microchip IDs.
- **Unified Today Checklist** — One place for all pets' daily meds with timestamped dose logs (prevents double-dosing!), undo support, and a daily adherence ring.
- **Medicine Safety Checks** — Live warning banner if a medicine name overlaps with a pet's recorded allergies or "Do Not Give" items.
- **Refill Countdowns** — Tracks doses remaining with estimated days left and low-refill alerts.
- **Vet Visit Tracker** — Upcoming & past timelines with clinic, vet name, cost, notes, and one-tap completion.
- **Emergency Card** — Fast-access modal with microchip ID, allergies, active medications, and tap-to-call buttons for your ER and primary vet.
- **Light, Dark & System Themes** — Calm, rounded Material 3 UI in soft teal & sage green.
- **100% Offline** — Local SQLite database; zero accounts, ads, or cloud tracking.

## Build the Android APK

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

The built APK will be located at:
`build/app/outputs/flutter-apk/app-release.apk`
