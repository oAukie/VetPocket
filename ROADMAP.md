# VetPocket Release Roadmap

## v0.1.x → v0.2.0 (Completed ✅)
- [x] **v0.1.0-beta** — Foundation: Onboarding tutorial, multi-pet profiles, medicine tracker, Today checklist, vet visits, Emergency Card, offline SQLite, auto-updater
- [x] **v0.1.0-beta.2** — Fresh start (no auto-loaded demo data), personalized onboarding wizard, owner greeting & `lb`/`kg` unit preference
- [x] **v0.1.1** — Local Reminders & Notification Alerts (daily doses, 24h/2h vet visits, low refills, Quiet Hours, test notification)
- [x] **v0.1.2** — Vaccinations, interactive Weight Trend Chart & Weight-Change Dosage Alert (≥10% shift)
- [x] **v0.1.3** — Symptom & Behavior Diary with severity slider & camera/gallery photo notes
- [x] **v0.1.4** — Vet Visit Prep Checklist (auto-fill + vet answers) & Expense Tracker breakdown
- [x] **v0.1.5** — Pet Sitter Handoff Card & Local JSON Backup/Restore (Merge or Replace)
- [x] **v0.2.0** — Major Update: Printable/shareable PDF Vet Health Summary, 28-day Dose Adherence Heatmap, global search bars, Health Alerts hub & full polish

## v0.2.x → v0.3.0 (Food, Water & Daily Care)
- [x] **v0.2.1** — *Food & Water Tracker Foundation*
  - Track food feedings (meal type, food name/brand, exact **amount & unit** — `cups`, `oz`, `g`, `tbsp`, `tsp`, `cans`, `scoops`, `pouches`, `pellets`, `crickets`, `pinches` — appetite status, timestamp, notes)
  - **One-Tap Repeat Last Meal** button for fast daily feeding
  - Track **water refills** (Refilled, Fresh bowl & washed, Filter replaced, Misted / top-up + optional `oz` & bowl-washed checkbox)
  - Track **Pantry / Food Bag Supplies** with remaining/full bar, **Low Stock** alerts, **Refill to Full**, and **auto-deduct** when a meal is linked to a supply
  - Integrated into **Today**, **Pet Detail → Food tab**, **Settings → Backup/Restore (`formatVersion 2`)**, and **Pet Sitter Handoff**
- [ ] **v0.2.2** — *Daily Feeding & Water Goals + Meal Reminders* *(proposed)*
  - Per-pet daily target amount (e.g., `2 cups/day`) & water refill goal (e.g., `2 fresh refills/day`) with progress ring on Today
  - Scheduled meal & water-change reminder notifications (respecting Quiet Hours)
- [ ] **v0.2.3** — *Appetite & Hydration Shift Alerts* *(proposed)*
  - Flags skipped/refused meals or drops vs. 7-day average and prompts logging to the Symptom Diary + auto-adds to Vet Visit Prep Checklist
- [ ] **v0.2.4** — *Pantry Bag Cost-Per-Day & Expense Auto-Sync* *(proposed)*
  - Record bag/can price & open date; estimates days of food remaining, monthly feeding cost, and optionally posts to Expenses
- [ ] **v0.2.5** — *Potty, Litter Box & Enclosure Maintenance Log* *(proposed)*
  - Quick multi-species log for walks/potty, litter box cleans, reptile misting/substrate changes, and aquarium water changes
- [ ] **v0.3.0** — *Major Update: Custom App Icon, Nutrition PDF Section & Full Polish* *(proposed)*
  - Custom VetPocket teal/sage launcher icon & splash screen
  - Feeding, water & pantry summaries added to the printable PDF Vet Health Summary & expanded Sitter Care Card
