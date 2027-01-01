# VetPocket

**VetPocket** is a warm, offline-first Android app for tracking your pets' **medicines**, **dose history**, **vaccinations**, **weights**, **symptoms & photos**, **vet visits**, **expenses**, and **emergency safety info** — distributed directly as a sideloadable APK.

## Current Version: `v0.8.0-beta` (build 45)

VetPocket is currently in **Beta** — all GitHub Releases are titled **`-beta`** and marked **Pre-release** until a full release is explicitly declared.

Completed **`v0.1.0-beta` → `v0.2.0-beta` → `v0.3.0-beta` → `v0.3.1-beta` → `v0.4.0-beta` → `v0.5.0-beta` → `v0.6.0-beta` → `v0.7.0-beta` → `v0.8.0-beta`**! See [ROADMAP.md](ROADMAP.md) and [CHANGELOG.md](CHANGELOG.md).

## Feature Highlights (`v0.8.0-beta`)
- **Accessible `StatusBanner`, Species Polish & Modular Architecture (`v0.7.1-beta`–`v0.7.3-beta`)** — Unified theme-aware alert banners, species-smart symptom watch-outs + care tips on every pet profile, smart default feeding units, and extracted `lib/widgets/today_widgets.dart`.
- **Populated Multi-Pet & Accessibility Polish (`v0.7.4-beta`–`v0.8.0-beta`)** — Fixed narrow-phone (`360×720`) overflows across 8 components, verified all 4 Food/Water/Pantry/Care tabs, all 5 Pet Detail tabs, and `1.3×` font scaling (**89/89 tests passing**).
- **Performance, Atomic Safety & Storage Health (`v0.6.1-beta`–`v0.7.0-beta`)** — Targeted single-table SQLite reloads, O(1) lookup maps, memoized alerts, DPR-scaled thumbnails, single-transaction atomic restores, startup `openDatabase` race fix, off-main-thread `compute()` backup codecs, SQLite `VACUUM`, and orphan media cleanup.
- **Split `arm64-v8a` APKs (~22 MB!), Widget v2, Restore Diff & What's New (`v0.6.0-beta`)** — ~65% smaller `arm64-v8a` APK downloads (universal APK also attached), visual daily progress bar on the home widget, backup diff preview, and automatic What's New sheet.
- **Full Offline Suite** — Multi-pet profiles, meds & flexible schedules, vet visits & prep checklists, food/water/pantry/care logs, Vault, Biometric Lock, Routines, Sitter Mode, Contacts, Expenses & ZIP media backups.

## Build the Android APK

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release --split-per-abi --target-platform android-arm64 --build-name=0.8.0-beta --build-number=45
```
