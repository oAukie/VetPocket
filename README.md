# VetPocket

**VetPocket** is a warm, offline-first Android app for tracking your pets' **medicines**, **dose history**, **vaccinations**, **weights**, **symptoms & photos**, **vet visits**, **expenses**, and **emergency safety info** — distributed directly as a sideloadable APK.

## Current Version: `v0.3.1` (build 15)

Completed **`v0.1.0-beta` → `v0.2.0` → `v0.3.0` → `v0.3.1`** (permanent release signing for seamless in-place APK updates)! See [ROADMAP.md](ROADMAP.md) and [CHANGELOG.md](CHANGELOG.md).

## Feature Highlights (`v0.2.0`)
- **Fresh Personalized Onboarding** — Always starts clean; asks your name, `lb`/`kg` preference, auto-update toggle, and optional first pet.
- **Unified Today Dashboard** — Daily adherence ring, one-tap timestamped dose checklist (prevents double-dosing), Health Alerts (overdue vaccines & ≥10% weight-change dosage shifts), Refill Alerts, and **28-Day Dose Adherence Heatmap**.
- **Local Reminders (`v0.1.1`)** — Daily dose reminders, 24h & 2h vet appointment alerts, low-refill alerts, configurable **Quiet Hours**, and test notification button.
- **Vaccines, Weight Chart & Dosage Alert (`v0.1.2`)** — Due-date badges, custom-painted weight trend chart (`lb`/`kg`), and automatic warning when weight shifts ≥10% from prescribed weight.
- **Symptom & Behavior Diary (`v0.1.3`)** — Multi-species tags, 1–5 severity slider, and private camera/gallery photo notes.
- **Vet Visit Prep Checklist & Expenses (`v0.1.4`)** — Auto-fills questions from overdue vaccines, low refills, dosage alerts, and 30-day symptoms; records vet answers; tracks total vet/medicine/supply spend by category.
- **Pet Sitter Handoff & Local Backup (`v0.1.5`)** — One-tap copy/share care summary and offline JSON Backup/Restore (Merge or Replace).
- **PDF Vet Health Summary (`v0.2.0`)** — Printable/shareable PDF report with profile, safety alerts, meds, vaccines, weights, symptoms, visits, and emergency contacts.
- **Search, Themes & Auto-Update** — Instant search on Meds & Visits, Light/Dark/System Material 3 themes, and built-in GitHub Releases APK updater.

## Build the Android APK

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release --build-name=0.2.0 --build-number=8
```
