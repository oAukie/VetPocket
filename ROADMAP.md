# VetPocket Release Roadmap

VetPocket is an offline-first Android APK pet medicine & vet visit tracker built with Flutter (Material 3).

## Planned Milestones

- **v0.1.0-beta** — *Foundation & First Launch* ✅
  - Interactive 5-slide onboarding tutorial (replayable anytime) + optional sample pets
  - Multi-pet profiles across all species (dog, cat, bird, reptile, small pet, fish, horse, other)
  - Medicine tracker with schedule times, refill countdown bars, PRN logging, and live Allergy / "Do Not Give" safety checks
  - Unified multi-pet **Today** checklist with timestamped dose history & daily adherence ring
  - Vet Visit tracker (upcoming/past, clinic, vet name, cost, notes, quick complete)
  - Emergency Card modal with microchip ID, allergies, active meds, and tap-to-call vet/ER buttons
  - Offline SQLite persistence & soft teal/sage Light / Dark / System themes

- **v0.1.1** — *Local Reminders & Notification Alerts*
  - On-device scheduled Android notifications for medicine doses & upcoming vet appointments (24h & 2h before)
  - Low-refill alerts and quick-action "Mark Given" / snooze controls

- **v0.1.2** — *Vaccinations, Weight Chart & Dosage Alert*
  - Vaccination records with due-date tracking & overdue badges
  - Weight & health log with interactive trend chart
  - **Weight-Change Dosage Alert**: gently flags meds to double-check with the vet when weight changes ≥10% from prescribed weight

- **v0.1.3** — *Symptom & Behavior Diary*
  - Quick symptom/behavior tags (vomiting, appetite, lethargy, coughing, limping, shedding, etc.)
  - Severity scale, photo attachments from camera/gallery, timeline view

- **v0.1.4** — *Vet Visit Prep Checklist & Expense Tracking*
  - **Vet Visit Prep Checklist**: auto-surface overdue vaccines, low refills, recent symptoms, dosage alerts, and custom questions to ask during visits; check off and save vet answers
  - Vet expense & medicine cost breakdown by pet, category, and month

- **v0.1.5** — *Pet Sitter Handoff & Local Backup/Restore*
  - One-tap shareable **Pet Sitter Handoff Card** (today's meds, allergies, care notes, emergency vet)
  - Local/encrypted JSON backup export & restore for moving to a new phone

- **v0.2.0** — *Major Update: PDF Vet Summary & Polish*
  - Printable/shareable **PDF Health Summary** for vet appointments
  - Global search & filters, dose adherence calendar heatmap, motion polish, and release APK QA
