# VetPocket Release Roadmap (Active Beta)

> **Status:** VetPocket is still in **Beta**. Every release stays labeled `-beta` and marked as a **Pre-release** on GitHub until a full release is explicitly approved.

## v0.1.x-beta → v0.2.0-beta
- [x] **v0.1.0-beta** — Foundation: Onboarding tutorial, multi-pet profiles, medicine tracker, Today checklist, vet visits, Emergency Card, offline SQLite, auto-updater
- [x] **v0.1.0-beta.2** — Fresh start (no auto-loaded demo data), personalized onboarding wizard, owner greeting & `lb`/`kg` unit preference
- [x] **v0.1.1-beta** — Local Reminders & Notification Alerts (daily doses, 24h/2h vet visits, low refills, Quiet Hours, test notification)
- [x] **v0.1.2-beta** — Vaccinations, interactive Weight Trend Chart & Weight-Change Dosage Alert (≥10% shift)
- [x] **v0.1.3-beta** — Symptom & Behavior Diary with severity slider & camera/gallery photo notes
- [x] **v0.1.4-beta** — Vet Visit Prep Checklist (auto-fill + vet answers) & Expense Tracker breakdown
- [x] **v0.1.5-beta** — Pet Sitter Handoff Card & Local JSON Backup/Restore (Merge or Replace)
- [x] **v0.2.0-beta** — Major Beta Update: Printable/shareable PDF Vet Health Summary, 28-day Dose Adherence Heatmap, global search bars, Health Alerts hub & full polish

## v0.2.x-beta → v0.3.0-beta
- [x] **v0.2.1-beta** — Food & Water Tracker Foundation (meal type, food name, exact amount & unit, Repeat Last Meal, water refills, pantry stock & auto-deduct)
- [x] **v0.2.2-beta** — Daily Feeding & Water Goals + Scheduled Meal Reminder Notifications (respecting Quiet Hours)
- [x] **v0.2.3-beta** — Appetite & Hydration Shift Alerts (refused meals in 48h, ≥30% drop vs 7-day average, missed water refill) with one-tap Symptom Diary log & Vet Prep auto-fill
- [x] **v0.2.4-beta** — Pantry Bag Cost-Per-Day Calculator, Days-Left Estimate & Expense Auto-Sync
- [x] **v0.2.5-beta** — Potty, Litter Box & Habitat/Enclosure Maintenance Log (`Care` tab)
- [x] **v0.3.0-beta** — Major Beta Update: Custom VetPocket Android Launcher Icon, Nutrition & Care PDF Summary, Expanded Pet Sitter Meal/Care Card, `formatVersion 3` JSON backups & clearer Private-Repo Auto-Update setup helper
- [x] **v0.3.1-beta** — Permanent release signing for seamless in-place APK updates, clean Update Dialog release notes & public-repo banner cleanup

## v0.3.x-beta → v0.4.0-beta
- [x] **v0.3.2-beta** — Real Pet Photos & Avatars (camera/gallery, stored offline, emoji fallback)
- [x] **v0.3.3-beta** — Notification Quick Actions (`Mark Given`, `Snooze 30m`, `Mark Fed`) & per-pet mute toggles
- [x] **v0.3.4-beta** — Offline Document Vault (PDF/image attachments for labs, vaccines, prescriptions, receipts)
- [x] **v0.3.5-beta** — Android Home Screen Widget & Long-Press App Shortcuts
- [x] **v0.3.6-beta** — Monthly Expense Charts, Budget Alerts & CSV Export
- [x] **v0.4.0-beta** — Major Beta Update: Unified Pet Activity Timeline, Auto-Backup Reminders, Offline PIN App Lock, `formatVersion 4` backups, SQLite `v7` & CI Node 24 action upgrades

## v0.4.x-beta → v0.5.0-beta
- [x] **v0.4.1-beta** — Biometric Unlock & Auto-Lock Timer (native Android `BiometricPrompt` alongside PIN + Immediately / 1m / 5m / Manual) + **Instant Undo Bar & Edit Any Past Log**
- [x] **v0.4.2-beta** — Flexible Med Schedules & Dose Calendar (every-other-day, custom weekdays, tapering notes, monthly given/skipped/missed calendar) + **"Skip Today" (with reason) & Travel Time-Zone Shift**
- [x] **v0.4.3-beta** — Sitter Mode & Care Pack Export (focused view hiding expenses/vault receipts + shareable PDF care pack) + **One-Tap Routine Bundles ("Morning / Night Care")**
- [x] **v0.4.4-beta** — Vet Clinic & Care Contacts Directory (reusable clinics, specialists, groomers, boarding & poison-control numbers with call/email/maps) + **One-Tap Vet & Refill Message Templates**
- [x] **v0.4.5-beta** — Recurring Care Tasks & Pet Milestones (flea/tick, heartworm, nail trims, grooming, filter swaps, dental cleanings + birthday countdowns) + **Interactive Home Screen Widget Buttons** (`+ Dose` / `+ Meal` / `+ Water`)
- [x] **v0.5.0-beta** — Major Beta Update: **Customizable Today Dashboard** (show/hide & drag-reorder cards), **Top Pet Switcher Strip** (with per-pet accent colors), Full `.zip` Media Backups (JSON + photos & vault files), Weekly Care Digest, Global Search & Accessibility Polish

### Completed Optimizations (`v0.5.0-beta`)
- [x] **Parallel SQLite reloads + targeted table writes** — Replaced serial `reloadAll()` with `Future.wait` batching and table-scoped reloads on common edits
- [x] **SQLite query indexes** — Added indexes on `pet_id` and timestamp columns across 8 hot tables
- [x] **UI rebuild & memoization pass** — Cached `todaySchedule` / `combinedExpenses` and used `context.select` on `HomeShell`
- [x] **Smooth image & file rendering** — Cached file existence checks and added `cacheWidth`/`cacheHeight` thumbnail decoding in `PetAvatar`
- [x] **Smaller APK & R8 shrinking** — Enabled `isMinifyEnabled` / `isShrinkResources` with safe `proguard-rules.pro` keep rules
- [x] **Smart notification & widget sync** — Fingerprint dedup skips redundant `cancelAll()`/reschedules and unchanged home-widget updates
- [x] **Orphaned media cleanup** — Safely deletes replaced/removed pet photos, symptom photos, and vault files when records or pets are deleted

## v0.5.x-beta → v0.6.0-beta
- [x] **v0.5.1-beta** — Edit Any Past Meal, Water & Care Log + Universal Undo Bars
- [x] **v0.5.2-beta** — Floating **`+` Speed Dial** on Today (Meal / Water / Care / Med / Visit) + one-tap **Repeat Last Meal** directly on Today's Food & Water card
- [x] **v0.5.3-beta** — On-Track Adherence Streaks per pet + auto-collapsing **"Done today"** list
- [x] **v0.5.4-beta** — Smarter Pantry Linking (live *"~X days left"* chip inside Log Meal dialog + one-tap Restock straight to Expenses)
- [x] **v0.5.5-beta** — Live Per-Pet Accent Color Tint across filtered screens + **Compact / Comfortable** list density toggle for multi-pet households
- [x] **v0.6.0-beta** — Major Beta Update: Split **`arm64-v8a`** APK builds (~50% smaller downloads with smart auto-updater selection), **Home Widget v2** (visual daily progress bar + next dose & meal), **Backup Restore Diff Preview**, and automatic **What's New** sheet after updates


