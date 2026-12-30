# VetPocket

**VetPocket** is a warm, offline-first Android app for tracking your pets' **medicines**, **dose history**, **vaccinations**, **weights**, **symptoms & photos**, **vet visits**, **expenses**, and **emergency safety info** — distributed directly as a sideloadable APK.

## Current Version: `v0.4.0-beta` (build 21)

VetPocket is currently in **Beta** — all GitHub Releases are titled **`-beta`** and marked **Pre-release** until a full release is explicitly declared. Existing git tags `v0.2.0`–`v0.3.1` were kept unchanged for link and semver compatibility; all future tags include `-beta` (starting with `v0.4.0-beta`).

Completed **`v0.1.0-beta` → `v0.2.0-beta` → `v0.3.0-beta` → `v0.3.1-beta` → `v0.4.0-beta`**! See [ROADMAP.md](ROADMAP.md) and [CHANGELOG.md](CHANGELOG.md).

## Feature Highlights (`v0.4.0-beta`)
- **Fresh Personalized Onboarding** — Always starts clean; asks your name, `lb`/`kg` preference, auto-update toggle, and optional first pet.
- **Real Pet Photos & Multi-Species Profiles (`v0.3.2-beta`)** — Store camera/gallery photos offline with species emoji fallback.
- **Unified Today Dashboard** — Daily adherence ring, one-tap dose checklist, Food & Water Today card, Health Alerts, Refill Alerts, Budget & Backup alerts, Vault & Timeline shortcuts, and **28-Day Dose Adherence Heatmap**.
- **Smart Local Reminders (`v0.1.1-beta` / `v0.3.3-beta`)** — Daily dose & meal reminders with **`Mark Given` / `Snooze 30m` / `Mark Fed`** quick actions, 24h & 2h vet visit alerts, low-refill alerts, **Quiet Hours**, and **per-pet mute toggles**.
- **Offline Document Vault (`v0.3.4-beta`)** — Attach lab PDFs, vaccine records, prescriptions, X-rays, and receipts offline with image previews, sharing, and categories.
- **Home Screen Widget & App Shortcuts (`v0.3.5-beta`)** — Native Android home widget showing today's doses/meals/next due item plus 4 long-press launcher shortcuts.
- **Expense Charts, Budgets & CSV (`v0.3.6-beta`)** — 6-month category spend chart, monthly budget warnings (80%/100%), and CSV export.
- **Unified Activity Timeline, Auto-Backup Reminders & PIN Lock (`v0.4.0-beta`)** — Chronological timeline across all 9 log types, configurable backup reminders (`formatVersion 4` JSON backups), and offline salted SHA-256 PIN app lock.
- **PDF Vet Health Summary & Sitter Card** — Shareable vet health report and pet sitter handoff card.
- **Search, Themes & Permanent-Key Auto-Update** — Instant search, Light/Dark/System themes, permanent APK release signing, and GitHub Releases auto-updater.

## Build the Android APK

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release --build-name=0.4.0-beta --build-number=21
```
