# Changelog

## 0.2.0 (build 8) — Major Update
- Added printable/shareable **PDF Vet Health Summary** (`PdfSummaryService`) covering pet profile, safety/dosage alerts, active meds, 30-day dose count, vaccinations, weight history, recent symptoms, vet visits, and emergency contacts.
- Added **28-Day Dose Adherence Heatmap** widget on **Today** and each pet's **Overview** tab.
- Added **Search bars** on **Medicines** and **Vet Visits** tabs for instant filtering across pets, clinics, and meds.
- Added unified **Health Alerts** section on **Today** surfacing overdue/due-soon vaccines and weight-change dosage alerts.
- Upgraded SQLite schema safely to **v4** with non-destructive `onUpgrade` migrations preserving all existing user records.
- Updated **Settings** roadmap with all milestones `v0.1.0-beta.2` through `v0.2.0` complete.

## 0.1.5 (build 7)
- Added **Pet Sitter Handoff Card** (`HandoffService` & modal sheet) with copy & share sheet support covering active meds, schedules, allergies, "Do Not Give" alerts, care notes, microchip ID, and emergency vet numbers.
- Added **Local JSON Backup & Restore** (`BackupService`) with versioned export/share and Merge/Replace restore for transferring data between phones without any cloud account.

## 0.1.4 (build 6)
- Added **Vet Visit Prep Checklist** (`VisitPrepScreen`) with one-tap **Auto-fill** importing overdue vaccines, low refills, dosage alerts, and 30-day symptoms — plus custom questions, check-offs, and recorded vet answers.
- Added **Pet Expenses** tracker (`ExpensesScreen`) merging vet visit costs with manual medicine, vaccine, lab, and supply expenses, category breakdown bars, and pet filters.

## 0.1.3 (build 5)
- Added **Symptom & Behavior Diary** inside each pet's **Diary** tab with multi-species preset tags, 1–5 severity slider, notes, and camera/gallery **photo attachments** stored privately on-device.

## 0.1.2 (build 4)
- Added **Vaccination Records** with `Overdue` / `Due soon` / `Up to date` status badges.
- Added **Weight History & Trend Chart** (`WeightTrendChart`) supporting `lb` and `kg`.
- Added **Weight-Change Dosage Alert** flagging active medicines to check with the vet whenever current weight shifts ≥10% from prescribed weight.

## 0.1.1 (build 3)
- Added **Local Reminders & Notification Alerts** (`NotificationService`) using `flutter_local_notifications` with daily dose reminders, 24h & 2h vet visit reminders, low-refill morning alerts, boot receivers, configurable **Quiet Hours**, and a Test Notification button in Settings.

## 0.1.0-beta.2 (build 2)
- Fixed first launch to always start **completely fresh** (no pre-loaded sample pets unless explicitly requested from **Settings → Load Sample Pets**).
- Rebuilt the 5-step onboarding into a guided **Personalization Setup** asking for your name, preferred weight unit (`lb`/`kg`), auto-update preference, and optional first pet.
- Added **Settings → Personalization**.

## 0.1.0-beta (build 1)
- Initial sideloadable Android APK beta release with onboarding, multi-pet profiles, unified Today checklist, medicine safety warnings, vet visits, Emergency Card, light/dark/system themes, and in-app Auto-Update & Check for Updates.
