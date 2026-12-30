# VetPocket

**VetPocket** is a warm, offline-first Android app for tracking your pets' **medicines**, **dose history**, **vaccinations**, **weights**, **symptoms & photos**, **vet visits**, **expenses**, and **emergency safety info** — distributed directly as a sideloadable APK.

## Current Version: `v0.3.1-beta` (build 15)

VetPocket is currently in **Beta** — all GitHub Releases are titled **`-beta`** and marked **Pre-release** until a full release is explicitly declared. Existing git tags `v0.2.0`–`v0.3.1` were kept unchanged for link and semver compatibility; all future tags include `-beta` (starting with `v0.3.2-beta`).

Completed **`v0.1.0-beta` → `v0.2.0-beta` → `v0.3.0-beta` → `v0.3.1-beta`** (permanent release signing for seamless in-place APK updates)! See [ROADMAP.md](ROADMAP.md) and [CHANGELOG.md](CHANGELOG.md).

## Feature Highlights (`v0.3.1-beta`)
- **Fresh Personalized Onboarding** — Always starts clean; asks your name, `lb`/`kg` preference, auto-update toggle, and optional first pet.
- **Unified Today Dashboard** — Daily adherence ring, one-tap timestamped dose checklist (prevents double-dosing), Food & Water Today card, Health Alerts (overdue vaccines, ≥10% weight-change dosage shifts, appetite/hydration alerts), Refill Alerts, and **28-Day Dose Adherence Heatmap**.
- **Local Reminders (`v0.1.1-beta`)** — Daily dose & meal reminders, 24h & 2h vet appointment alerts, low-refill alerts, configurable **Quiet Hours**, and test notification button.
- **Vaccines, Weight Chart & Dosage Alert (`v0.1.2-beta`)** — Due-date badges, custom-painted weight trend chart (`lb`/`kg`), and automatic warning when weight shifts ≥10% from prescribed weight.
- **Symptom & Behavior Diary (`v0.1.3-beta`)** — Multi-species tags, 1–5 severity slider, and private camera/gallery photo notes.
- **Vet Visit Prep Checklist & Expenses (`v0.1.4-beta`)** — Auto-fills questions from overdue vaccines, low refills, dosage/nutrition alerts, and 30-day symptoms; records vet answers; tracks total vet/medicine/supply spend by category.
- **Pet Sitter Handoff & Local Backup (`v0.1.5-beta`)** — One-tap copy/share care summary (including feeding goals, pantry alerts & care notes) and offline JSON Backup/Restore (`formatVersion 3`, Merge or Replace).
- **Food, Water, Pantry & Care (`v0.2.1-beta`–`v0.2.5-beta`)** — Exact meal tracking, Repeat Last Meal, water refills, feeding goals, appetite/hydration shift alerts, pantry bag cost-per-day & expense auto-sync, plus potty/litter/habitat care logs.
- **PDF Vet Health Summary (`v0.2.0-beta` / `v0.3.0-beta`)** — Printable/shareable PDF report with profile, safety alerts, meds, vaccines, weights, symptoms, nutrition, pantry, care logs, visits, and emergency contacts.
- **Search, Themes & Auto-Update** — Instant search on Meds & Visits, Light/Dark/System Material 3 themes, permanent APK release signing (`v0.3.1-beta`), and built-in GitHub Releases APK updater.

## Build the Android APK

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release --build-name=0.3.1-beta --build-number=15
```
