# Changelog

## 0.2.1 (build 9)
- Added **Food & Water Tracker** (`FoodWaterScreen`, accessible from **Today → Food & Water**, **Pet Detail → Food tab**, and **Settings**):
  - **Feedings**: log meal type, food name/brand, exact **amount & unit** (`cups`, `oz`, `g`, `tbsp`, `tsp`, `cans`, `scoops`, `pouches`, `pellets`, `crickets`, `pinches`), appetite status (`Ate all` / `Ate some` / `Refused`), timestamp, notes, and **one-tap Repeat Last Meal**.
  - **Water Refills**: track refills, fresh bowl washes, filter replacements, and misting/top-ups with optional `oz` amount & bowl-cleaned checkbox.
  - **Pantry Supplies**: track remaining vs. full bag/can/bin amounts with **Low Stock** alerts, **Refill to Full**, and automatic stock deduction when logging a linked meal.
- Upgraded SQLite schema safely to **v5** with non-destructive `onUpgrade` migrations adding `feeding_logs`, `water_logs`, and `food_supplies`.
- Upgraded JSON Backup/Restore to **formatVersion 2** (backward-compatible with v1 backups) so food, water, and pantry supplies are backed up too.
- Updated **Pet Sitter Handoff Card** to optionally include each pet's latest feeding amount & food name.
- Updated [ROADMAP.md](ROADMAP.md) and **Settings** roadmap preview with **`v0.2.1` → `v0.2.5` → `v0.3.0`**.

## 0.2.0 (build 8) — Major Update
- Added printable/shareable **PDF Vet Health Summary** (`PdfSummaryService`) covering pet profile, safety/dosage alerts, active meds, 30-day dose count, vaccinations, weight history, recent symptoms, vet visits, and emergency contacts.
- Added **28-Day Dose Adherence Heatmap** widget on **Today** and each pet's **Overview** tab.
- Added **Search bars** on **Medicines** and **Vet Visits** tabs for instant filtering across pets, clinics, and meds.
- Added unified **Health Alerts** section on **Today** surfacing overdue/due-soon vaccines and weight-change dosage alerts.
- Upgraded SQLite schema safely to **v4** with non-destructive `onUpgrade` migrations preserving all existing user records.

## 0.1.5 (build 7)
- Added **Pet Sitter Handoff Card** and **Local JSON Backup & Restore** (Merge or Replace).

## 0.1.4 (build 6)
- Added **Vet Visit Prep Checklist** and **Pet Expenses** tracker.

## 0.1.3 (build 5)
- Added **Symptom & Behavior Diary** with multi-species tags, severity slider, and private photo attachments.

## 0.1.2 (build 4)
- Added **Vaccination Records**, **Weight Trend Chart**, and **Weight-Change Dosage Alert** (≥10% shift).

## 0.1.1 (build 3)
- Added **Local Reminders & Notification Alerts** with daily doses, 24h/2h vet visits, low refills, Quiet Hours, and test notification.

## 0.1.0-beta.2 (build 2)
- Fixed first launch to always start **completely fresh** and rebuilt onboarding into a guided **Personalization Setup** with `lb`/`kg` unit preference.

## 0.1.0-beta (build 1)
- Initial sideloadable Android APK beta release with onboarding, multi-pet profiles, unified Today checklist, medicine safety warnings, vet visits, Emergency Card, light/dark/system themes, and in-app Auto-Update & Check for Updates.
