# VetPocket

**VetPocket** is a warm, offline-first Android app for tracking your pets' **medicines**, **dose history**, **vaccinations**, **weights**, **symptoms & photos**, **vet visits**, **expenses**, and **emergency safety info** — distributed directly as a sideloadable APK.

## Current Version: `v0.7.0-beta` (build 39)

VetPocket is currently in **Beta** — all GitHub Releases are titled **`-beta`** and marked **Pre-release** until a full release is explicitly declared.

Completed **`v0.1.0-beta` → `v0.2.0-beta` → `v0.3.0-beta` → `v0.3.1-beta` → `v0.4.0-beta` → `v0.5.0-beta` → `v0.6.0-beta` → `v0.7.0-beta`**! See [ROADMAP.md](ROADMAP.md) and [CHANGELOG.md](CHANGELOG.md).

## Feature Highlights (`v0.7.0-beta`)
- **Performance, Atomic Safety & Isolate Backups (`v0.6.1-beta`–`v0.6.4-beta`)** — Targeted single-table SQLite reloads, O(1) lookup maps, memoized health alerts, cached DPR-scaled thumbnails, single-transaction atomic restores, startup `openDatabase` race fix, and off-main-thread `compute()` JSON backup codecs.
- **Storage Health & Species Presets (`v0.6.4-beta`–`v0.6.5-beta`)** — Scan and clean unused media files + compact SQLite with `VACUUM` right from Settings, and tap species-smart care task presets for all 8 species.
- **Dark-Mode & Narrow-Phone Polish (`v0.6.3-beta`–`v0.7.0-beta`)** — Contrast fixes across alert banners, heatmaps, and FAB spinners, `360×720` overflow fixes on Today, and **69/69 tests** covering 15 screens in both light and dark mode.
- **Split `arm64-v8a` APKs (22.1 MB!), Widget v2, Restore Diff & What's New (`v0.6.0-beta`)** — ~65% smaller `arm64-v8a` APK downloads (universal APK also attached), visual daily progress bar on the home widget, backup diff preview, and automatic What's New sheet.
- **Full Offline Suite** — Multi-pet profiles, meds & flexible schedules, vet visits & prep checklists, food/water/pantry/care logs, Vault, Biometric Lock, Routines, Sitter Mode, Contacts, Expenses & ZIP media backups.

## Build the Android APK

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release --split-per-abi --target-platform android-arm64 --build-name=0.7.0-beta --build-number=39
```
