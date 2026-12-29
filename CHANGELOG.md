# Changelog

## 0.3.0 (build 14) — Major Update (Includes v0.2.2–v0.2.5)
- **v0.3.0** — Replaced default launcher icon with custom **VetPocket** teal/sage rounded paw + medical cross Android icons across all densities (`mdpi`–`xxxhdpi`).
- **v0.3.0** — Expanded **PDF Vet Health Summary** with Nutrition & Hydration targets, recent feedings table, water refills, pantry stock, and Care/Maintenance logs.
- **v0.3.0** — Expanded **Pet Sitter Handoff Card** with daily feeding goals, reminder times, low pantry alerts, and latest care/habitat notes.
- **v0.3.0** — Added clear **Private GitHub Repo Setup** banner inside **Settings → App Updates** explaining why unauthenticated checks fail on private repos and linking directly to the read-only token dialog.
- **v0.3.0** — Upgraded JSON Backup/Restore to **`formatVersion 3`** (backward-compatible with v1 & v2 backups) and SQLite schema safely to **`v6`**.
- **v0.2.5** — Added **Potty, Litter Box & Habitat/Enclosure Maintenance Log** (`CareLog`, new `Care` tab inside Food, Water & Care).
- **v0.2.4** — Added **Pantry Bag Cost-Per-Day Calculator**, **Days-Left Estimate** (based on daily feeding goal), and optional **"Also log cost to Expenses"** checkbox when adding/restocking food supplies.
- **v0.2.3** — Added **Appetite & Hydration Shift Alerts** (`computeNutritionAlerts`: flags refused meals in last 48h, ≥30% drop vs 7-day average, and missed daily water refill) on **Today → Health Alerts** with one-tap Symptom Diary logging and Vet Visit Prep auto-fill.
- **v0.2.2** — Added **Daily Feeding & Water Goals** (`FeedingGoal`) with progress bars and scheduled **meal/water reminder notifications** wired into `NotificationService` (respecting Quiet Hours).

## 0.2.1 (build 9)
- Added **Food & Water Tracker** (`FoodWaterScreen`, Today card, Pet Detail tab) with exact amounts/units, Repeat Last Meal, water refills, and pantry stock auto-deduction.

## 0.2.0 (build 8) — Major Update
- Added PDF Vet Health Summary, 28-day Dose Adherence Heatmap, global search bars, Health Alerts hub, and SQLite v4 migration.

## 0.1.0-beta → 0.1.5
- Built fresh personalized onboarding, multi-pet profiles, meds & safety warnings, Today checklist, vet visits, Emergency Card, auto-updater, local notifications & quiet hours, vaccinations, weight trend chart, 10% dosage alerts, symptom diary with photos, Visit Prep Checklist, expenses, Pet Sitter Handoff, and local JSON backup/restore.
