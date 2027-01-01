# Changelog

> **Status:** VetPocket is currently in **Beta**. All releases remain `-beta` pre-releases until a full release is explicitly declared.

## 0.8.0-beta (build 45) — Major Beta Update (Includes v0.7.1-beta–v0.7.4-beta)
- **v0.7.1-beta** — Created shared theme-aware `StatusBanner` widget and refactored duplicated light/dark alert containers across `MedFormScreen`, `PetDetailScreen`, and `SettingsScreen`.
- **v0.7.2-beta** — Extracted `TodaySpeedDial`, `AdherenceHeroCard`, `QuickActionChip`, `TodayDoseTile`, and `NextVisitCard` from `TodayScreen` into `lib/widgets/today_widgets.dart` (`today_screen.dart` reduced from 1,503 to 1,000 lines).
- **v0.7.3-beta** — Completed `SpeciesPresets` integration across the app: species-tailored symptom watch-outs + care tip banner on `PetDetailScreen` and species-default feeding units in `showFeedingGoalDialog`.
- **v0.7.4-beta** — Fixed populated narrow-phone (`360×720`) and large-font layout overflows across `StatusBadge`, `VisitsScreen`, `ExpensesScreen`, `MonthlyExpenseChart`, `SitterModeScreen`, `FoodWaterScreen` (Food & Water tabs), `PetDetailScreen` (Health & Food tabs), and `WeightTrendChart`.
- **v0.8.0-beta** — Added `AppState.seedForTest(...)` and `test/v080_populated_smoke_test.dart` covering 15 populated multi-pet screens in dark mode, all 4 `FoodWaterScreen` tabs, all 5 `PetDetailScreen` tabs, `1.3×` accessibility font scaling on `TodayScreen`, and O(1) lookup/memoization identity tests (**89/89 tests passing**).

## 0.7.0-beta (build 39) — Major Beta Update (Includes v0.6.1-beta–v0.6.5-beta)
- **v0.6.1-beta** — Replaced remaining single-row `reloadAll()` calls across `AppState` with targeted table-scoped SQLite reloads, and fixed `deleteWeightLog` to re-sync `pet.weightKg` to the new latest entry (or clear it when none remain).
- **v0.6.2-beta** — Added O(1) lookup maps (`_petMap`, `_medMap`, `_feedingGoalMap`, `_foodSupplyMap`), memoized `allDosageAlerts`, `allNutritionAlerts` (hour-bucketed), and `overdueVaccinations`, and eliminated synchronous `File.existsSync()` calls in `build()` via `PetAvatar.fileExistsCached` with DPR-scaled decoding and aspect-ratio preservation.
- **v0.6.3-beta** — Fixed cold-start `openDatabase` concurrency race, hardened `ALTER TABLE` migrations to ignore only duplicate-column errors, made backup restore / demo load / routine execution / time-zone shift atomic via SQLite batch transactions, fixed 7 dark-mode contrast issues (med safety banner, dosage alert, budget alert, private repo banner, vet answer callout, FAB spinner, heatmap mid-tone), and added defensive empty-pet guards.
- **v0.6.4-beta** — Added off-main-thread `compute()` JSON backup encode/decode (`encodeBackupAsync` / `decodeBackupAsync`), SQLite `VACUUM` compaction, and **Settings → Storage Health & Optimize** (`StorageHealthService`) to scan and clean unused media files.
- **v0.6.5-beta** — Added **species-smart quick-add preset chips** (`SpeciesPresets`) inside New Care Task dialogs for all 8 species, and fixed narrow-phone (`360×720`) horizontal overflows on `TodayScreen`.
- **v0.7.0-beta** — Added comprehensive light/dark `360×720` widget smoke tests covering 15 screens and 3 shared modals plus unit tests for `StorageHealthService`, `SpeciesPresets`, `PetAvatar.fileExistsCached`, and async backup codecs (**69/69 tests passing**).

## 0.6.0-beta (build 33) — Major Beta Update (Includes v0.5.1-beta–v0.5.5-beta)
- **v0.5.1-beta** — Added **Edit Any Past Meal, Water & Care Log** (including Date/Time timestamps) with **Universal Undo** snackbars on delete.
- **v0.5.2-beta** — Added **Floating `+` Speed Dial** on Today (`Meal`, `Water`, `Care`, `Med`, `Visit`) and one-tap **Repeat Last Meal** directly on the Today Food & Water card.
- **v0.5.3-beta** — Added **On-Track Adherence Streaks** (`computeStreakDays` chip on Today hero) and **auto-collapsing `"Done today"`** section for completed/skipped doses.
- **v0.5.4-beta** — Added **live `"~X days left"` pantry chip** inside Log Meal dialog and one-tap **Restock** shortcut with suggested bag amount & expense auto-sync.
- **v0.5.5-beta** — Added **Live Per-Pet Accent Theme** (filtering by a pet subtly tints app accents to their color tag) and **Compact / Comfortable** list density toggle in Settings.
- **v0.6.0-beta** — Added **split `arm64-v8a` APK CI builds** alongside universal APK (~50% smaller downloads; auto-updater prefers `arm64-v8a`), **Home Widget v2** (visual daily progress bar + next dose & meal together), **Backup Restore Diff Preview**, and automatic **What's New** sheet after updates.

## 0.5.0-beta (build 27) — Major Beta Update (Includes v0.4.1-beta–v0.4.5-beta + Optimizations)
- **v0.4.1-beta** — Added **Biometric Unlock** (native Android `BiometricPrompt`, zero plugins) + configurable **Auto-Lock Timer** (`Manual` / `Immediately` / `1m` / `5m`), **Instant Undo Bar** on dose logs, and **Edit Any Past Dose Log**.
- **v0.4.2-beta** — Added **Flexible Med Schedules** (every other day, custom Mon–Sun weekdays, tapering notes), **Dose Calendar** (given/skipped/missed monthly view), **"Skip Today" (with reason)**, and **Travel Time-Zone Shift**.
- **v0.4.3-beta** — Added **One-Tap Routine Bundles** (*"Morning / Night Care"*), **Sitter Mode** (hides expenses/vault receipts), and **PDF Care Pack** sharing.
- **v0.4.4-beta** — Added **Vet Clinic & Care Contacts Directory** (call/email/maps actions) and **One-Tap Vet & Refill Message Templates**.
- **v0.4.5-beta** — Added **Recurring Care Tasks & Pet Milestones** (flea/tick, heartworm, grooming, dental, habitat, birthday countdowns) and **Interactive Home Screen Widget Buttons** (`+ Dose`, `+ Meal`, `+ Water`).
- **v0.5.0-beta** — Added **Customizable Today Dashboard** (show/hide & drag-reorder cards), **Top Pet Switcher Strip** (per-pet accent tint), **Full `.zip` Media Backups** (`formatVersion 5`, bundles JSON + photos & vault files), **Weekly Care Digest**, **Global Search**, and SQLite `v8` migration.
- **Optimizations** — Parallel `Future.wait` reloads + table-scoped writes, 8 new SQLite indexes, memoized `todaySchedule`/`combinedExpenses`, `context.select` rebuild narrowing, cached `PetAvatar` thumbnail decoding (`cacheWidth`/`cacheHeight`), fingerprint-gated notification/widget sync, orphaned media cleanup, and **R8 code + resource shrinking**.

## 0.4.0-beta (build 21) — Major Beta Update (Includes v0.3.2-beta–v0.3.6-beta)
- **v0.3.2-beta** — Added **Real Pet Photos & Avatars** (camera/gallery picker stored offline in app documents, with seamless species emoji fallback across `PetAvatar` and `PetFormScreen`).
- **v0.3.3-beta** — Added **Notification Quick Actions** (`Mark Given`, `Snooze 30m`, `Mark Fed`) on Android dose & meal notifications plus **per-pet mute reminder toggles**.
- **v0.3.4-beta** — Added **Offline Document Vault** (`DocumentVaultScreen`, `PetDocument`, SQLite `v7`) for storing lab PDFs, vaccine records, prescriptions, X-rays, and receipts locally with preview, share, and delete.
- **v0.3.5-beta** — Added **Android Home Screen Widget** (`VetPocketWidgetProvider`: today's doses, meals/water, next due item) and 4 **Long-Press App Shortcuts** (`Log Meal`, `Medicines`, `Vet Visits`, `My Pets`).
- **v0.3.6-beta** — Added **Monthly Expense Bar Chart**, configurable **Monthly Budget with 80%/100% alert banners**, and **CSV Expense Export** (`ExpenseExportService`).
- **v0.4.0-beta** — Added **Unified Pet Activity Timeline** (all 9 record types merged chronologically with filters), **Auto-Backup Reminders** (7/14/30-day cadence + Today/Settings badges), **Offline PIN App Lock** (salted SHA-256 via `crypto`), **`formatVersion 4` JSON backups** (backward-compatible with v1–v3), and upgraded CI actions to Node 24 (`actions/checkout@v7`, `actions/upload-artifact@v7`).

## 0.3.1-beta (build 15) — Permanent Release Signing Fix
- Fixed **"App not installed"** error during in-place APK auto-updates by switching CI releases from ephemeral random debug keys to a **permanent VetPocket release keystore** stored securely in GitHub Actions Secrets (`ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`).
- Note: Upgrading *from* an older debug-signed build (`v0.2.1-beta` or `v0.3.0-beta`) to `v0.3.1-beta` requires a **one-time uninstall** (export a JSON backup first, uninstall old app, install `v0.3.1-beta`, then restore your backup). **Every update after `v0.3.1-beta` will update smoothly in-place with zero data loss!**
- Removed the stale **"Private GitHub Repo Setup"** banner from Settings (since `oAukie/VetPocket` is now public — the banner only appears if an auth error actually happens).
- Cleaned raw markdown (`**`, `` ` ``, `#`) out of **Update Available** release notes in `UpdateDialog`.
- Upgraded CI `actions/setup-java@v4` to `@v5`.

## 0.3.0-beta (build 14) — Major Beta Update (Includes v0.2.2-beta–v0.2.5-beta)
- **v0.3.0-beta** — Replaced default launcher icon with custom **VetPocket** teal/sage rounded paw + medical cross Android icons across all densities (`mdpi`–`xxxhdpi`).
- **v0.3.0-beta** — Expanded **PDF Vet Health Summary** with Nutrition & Hydration targets, recent feedings table, water refills, pantry stock, and Care/Maintenance logs.
- **v0.3.0-beta** — Expanded **Pet Sitter Handoff Card** with daily feeding goals, reminder times, low pantry alerts, and latest care/habitat notes.
- **v0.3.0-beta** — Added clear **Private GitHub Repo Setup** banner inside **Settings → App Updates** explaining why unauthenticated checks fail on private repos and linking directly to the read-only token dialog.
- **v0.3.0-beta** — Upgraded JSON Backup/Restore to **`formatVersion 3`** (backward-compatible with v1 & v2 backups) and SQLite schema safely to **`v6`**.
- **v0.2.5-beta** — Added **Potty, Litter Box & Habitat/Enclosure Maintenance Log** (`CareLog`, new `Care` tab inside Food, Water & Care).
- **v0.2.4-beta** — Added **Pantry Bag Cost-Per-Day Calculator**, **Days-Left Estimate** (based on daily feeding goal), and optional **"Also log cost to Expenses"** checkbox when adding/restocking food supplies.
- **v0.2.3-beta** — Added **Appetite & Hydration Shift Alerts** (`computeNutritionAlerts`: flags refused meals in last 48h, ≥30% drop vs 7-day average, and missed daily water refill) on **Today → Health Alerts** with one-tap Symptom Diary logging and Vet Visit Prep auto-fill.
- **v0.2.2-beta** — Added **Daily Feeding & Water Goals** (`FeedingGoal`) with progress bars and scheduled **meal/water reminder notifications** wired into `NotificationService` (respecting Quiet Hours).

## 0.2.1-beta (build 9)
- Added **Food & Water Tracker** (`FoodWaterScreen`, Today card, Pet Detail tab) with exact amounts/units, Repeat Last Meal, water refills, and pantry stock auto-deduction.

## 0.2.0-beta (build 8) — Major Beta Update
- Added PDF Vet Health Summary, 28-day Dose Adherence Heatmap, global search bars, Health Alerts hub, and SQLite v4 migration.

## 0.1.0-beta → 0.1.5-beta
- Built fresh personalized onboarding, multi-pet profiles, meds & safety warnings, Today checklist, vet visits, Emergency Card, auto-updater, local notifications & quiet hours, vaccinations, weight trend chart, 10% dosage alerts, symptom diary with photos, Visit Prep Checklist, expenses, Pet Sitter Handoff, and local JSON backup/restore.
