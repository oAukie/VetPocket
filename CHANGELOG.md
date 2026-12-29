# Changelog

## 0.1.0-beta.2 (build 2)
- Fixed first launch to always start **completely fresh** (no pre-loaded sample pets unless explicitly requested from **Settings → Load Sample Pets**).
- Rebuilt the 5-step onboarding into a guided **Personalization Setup**: asks for your name (used for personalized greetings on the Today tab), preferred weight unit (`lb` / `kg`), auto-update preference, and an optional form to add your own first pet right away.
- Added **Settings → Personalization** to edit your name or switch between `lb` and `kg` anytime.

## 0.1.0-beta (build 1)
- Initial sideloadable Android APK beta release of **VetPocket**.
- Added 5-slide informative onboarding tutorial with replay option in Settings and optional sample pets (Milo, Cleo, Pip).
- Added offline SQLite database (`sqflite`) for pets, medications, timestamped dose logs, and vet visits.
- Added unified multi-pet **Today** dashboard with daily adherence progress ring, dose checklist (with undo), refill alerts, and next vet visit card.
- Added multi-species **Pets** manager with color tags, weight, age calculator, microchip ID, allergies, "Do Not Give" safety flags, and tap-to-call **Emergency Card**.
- Added **Medicines** manager with status filters, schedule time pickers, PRN dose logging, refill countdown bar, and live allergy/safety warning banner when adding or editing meds.
- Added **Vet Visits** manager with Upcoming/Past views, clinic auto-fill, cost tracking, notes, and quick Mark Completed action.
- Added **Settings** with System/Light/Dark theme switcher, tutorial replay, sample data loader, clear-data confirmation, and release roadmap preview.
- Added **Auto-Update & Check for Updates** (`UpdateService`, `UpdateDialog`, and **Settings → App Updates**) with silent 6-hour launch auto-checks, manual update check button, beta opt-in, private-repo GitHub token or custom JSON feed support, streaming APK download progress bar, and one-tap Android installer launch.
