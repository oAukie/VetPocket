# VetPocket

**VetPocket** is a warm, offline-first Android app for tracking your pets' **medicines**, **dose history**, **vaccinations**, **weights**, **symptoms & photos**, **vet visits**, **expenses**, and **emergency safety info** — distributed directly as a sideloadable APK.

## Current Version: `v0.5.0-beta` (build 27)

VetPocket is currently in **Beta** — all GitHub Releases are titled **`-beta`** and marked **Pre-release** until a full release is explicitly declared.

Completed **`v0.1.0-beta` → `v0.2.0-beta` → `v0.3.0-beta` → `v0.3.1-beta` → `v0.4.0-beta` → `v0.5.0-beta`**! See [ROADMAP.md](ROADMAP.md) and [CHANGELOG.md](CHANGELOG.md).

## Feature Highlights (`v0.5.0-beta`)
- **Customizable Today Dashboard & Pet Switcher Strip** — Show/hide & drag-reorder cards, filter everything by pet with color-accented avatars, and see your **Weekly Care Digest** at a glance.
- **One-Tap Routine Bundles (`v0.4.3-beta`)** — Group morning/evening meds, meal, water, and care note into a single **Run Now** button.
- **Flexible Meds, Dose Calendar & Safety (`v0.4.2-beta`)** — Every-other-day, custom Mon–Sun weekdays, tapering plans, monthly given/skipped/missed calendar, **Skip Today** (with reason), **Instant Undo**, and **Travel Time-Zone Shift**.
- **Sitter Mode, Contacts & Message Templates (`v0.4.3-beta`–`v0.4.4-beta`)** — Focused caregiver view hiding expenses/receipts, PDF Care Pack export, reusable vet/ER/groomer directory (call/email/maps), and one-tap refill/appointment messages.
- **Care Tasks & Interactive Home Widget (`v0.4.5-beta`)** — Recurring tasks (flea/tick, heartworm, grooming, dental, habitat) + birthday countdowns, plus clickable **`+ Dose` / `+ Meal` / `+ Water`** buttons on the Android home widget.
- **Biometric Unlock & Auto-Lock (`v0.4.1-beta`)** — Native Android `BiometricPrompt` alongside salted SHA-256 PIN lock with configurable auto-lock timer.
- **Full `.zip` Media Backups & Global Search (`v0.5.0-beta`)** — Back up and restore JSON data *plus* pet photos, symptom photos, and document vault files (`formatVersion 5`, SQLite `v8`), and search across all records instantly.
- **Performance & Size Optimizations** — Parallel/targeted DB reloads, 8 SQLite indexes, memoized derived state, downscaled photo thumbnails, smart notification/widget sync, orphaned media cleanup, and R8 shrinking.

## Build the Android APK

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release --build-name=0.5.0-beta --build-number=27
```
