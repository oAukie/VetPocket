# VetPocket

**VetPocket** is a warm, offline-first Android app for tracking your pets' **medicines**, **dose history**, **vaccinations**, **weights**, **symptoms & photos**, **vet visits**, **expenses**, and **emergency safety info** — distributed directly as a sideloadable APK.

## Current Version: `v0.6.0-beta` (build 33)

VetPocket is currently in **Beta** — all GitHub Releases are titled **`-beta`** and marked **Pre-release** until a full release is explicitly declared.

Completed **`v0.1.0-beta` → `v0.2.0-beta` → `v0.3.0-beta` → `v0.3.1-beta` → `v0.4.0-beta` → `v0.5.0-beta` → `v0.6.0-beta`**! See [ROADMAP.md](ROADMAP.md) and [CHANGELOG.md](CHANGELOG.md).

## Feature Highlights (`v0.6.0-beta`)
- **Floating `+` Speed Dial, Streaks & Auto-Collapse (`v0.5.2-beta`–`v0.5.3-beta`)** — Log meals, water, care, meds, or visits straight from Today, see your consecutive-day **streak badge**, repeat last meal in one tap, and keep remaining doses front and center with an auto-collapsing **Done today** section.
- **Edit Any Past Log & Universal Undo (`v0.5.1-beta`)** — Tap past meals, water refills, care logs, or doses to edit timestamps, amounts, or notes, with instant Undo bars on delete.
- **Smarter Pantry & Live Restock (`v0.5.4-beta`)** — See *"~X days left"* right inside Log Meal and restock bags in one tap with optional Expense sync.
- **Live Per-Pet Theme & Compact Density (`v0.5.5-beta`)** — App accents subtly adapt when filtering by a pet, plus a **Compact / Comfortable** list density toggle in Settings.
- **Split `arm64-v8a` APKs, Widget v2, Restore Diff & What's New (`v0.6.0-beta`)** — Faster, ~50% smaller `arm64-v8a` APK downloads (universal APK also attached), visual daily **progress bar** on the home widget, backup **Current vs. Backup diff preview**, and an automatic **What's New** sheet after updates.
- **Customizable Today Dashboard, Routines, Sitter Mode, Contacts, Care Tasks, Vault, Biometric Lock & ZIP Backups** — Everything from `v0.1.0-beta`–`v0.5.0-beta` included offline with zero cloud accounts.

## Build the Android APK

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release --split-per-abi --target-platform android-arm64 --build-name=0.6.0-beta --build-number=33
```
