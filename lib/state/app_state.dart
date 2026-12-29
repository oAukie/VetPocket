import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../data/app_database.dart';
import '../data/sample_data.dart';
import '../models/dose_log.dart';
import '../models/medication.dart';
import '../models/pet.dart';
import '../models/vet_visit.dart';
import '../services/update_service.dart';

class TodayDoseItem {
  final Pet pet;
  final Medication medication;
  final String scheduledSlot; // e.g. "08:00"
  final DoseLog? log;

  const TodayDoseItem({
    required this.pet,
    required this.medication,
    required this.scheduledSlot,
    this.log,
  });

  bool get isGiven => log != null;
}

class AppState extends ChangeNotifier {
  static const String _kOnboardingKey = 'onboarding_complete_v1';
  static const String _kThemeModeKey = 'theme_mode_v1';
  static const String _kOwnerNameKey = 'owner_name_v1';
  static const String _kUsePoundsKey = 'use_pounds_v1';
  static const String _kAutoCheckUpdatesKey = 'auto_check_updates_v1';
  static const String _kIncludePreReleasesKey = 'include_prereleases_v1';
  static const String _kGithubTokenKey = 'github_update_token_v1';
  static const String _kCustomFeedUrlKey = 'custom_update_feed_url_v1';
  static const String _kLastUpdateCheckKey = 'last_update_check_v1';
  static const _uuid = Uuid();

  final AppDatabase _db = AppDatabase.instance;
  final UpdateService _updateService = UpdateService();

  bool _isInitialized = false;
  bool _onboardingComplete = false;
  ThemeMode _themeMode = ThemeMode.system;
  String _ownerName = '';
  bool _usePounds = true;

  bool _autoCheckUpdates = true;
  bool _includePreReleases = true;
  String _githubUpdateToken = '';
  String _customUpdateFeedUrl = '';
  DateTime? _lastUpdateCheck;
  bool _checkingUpdates = false;
  UpdateCheckResult? _lastUpdateResult;

  List<Pet> _pets = [];
  List<Medication> _medications = [];
  List<DoseLog> _doseLogs = [];
  List<VetVisit> _vetVisits = [];

  bool get isInitialized => _isInitialized;
  bool get onboardingComplete => _onboardingComplete;
  ThemeMode get themeMode => _themeMode;
  String get ownerName => _ownerName;
  bool get usePounds => _usePounds;
  String get weightUnitLabel => _usePounds ? 'lb' : 'kg';

  String formatWeight(double? weightKg) {
    if (weightKg == null) return 'Not recorded';
    if (_usePounds) {
      final lb = weightKg * 2.20462;
      return '${lb.toStringAsFixed(lb < 1 ? 2 : 1)} lb';
    }
    return '${weightKg.toStringAsFixed(weightKg < 1 ? 3 : 1)} kg';
  }

  double? weightInputToKg(String raw) {
    final parsed = double.tryParse(raw.trim());
    if (parsed == null || parsed <= 0) return null;
    return _usePounds ? (parsed / 2.20462) : parsed;
  }

  String weightKgToInput(double? weightKg) {
    if (weightKg == null) return '';
    if (_usePounds) {
      final lb = weightKg * 2.20462;
      return lb.toStringAsFixed(lb < 1 ? 2 : 1);
    }
    return weightKg.toStringAsFixed(weightKg < 1 ? 3 : 1);
  }

  bool get autoCheckUpdates => _autoCheckUpdates;
  bool get includePreReleases => _includePreReleases;
  String get githubUpdateToken => _githubUpdateToken;
  String get customUpdateFeedUrl => _customUpdateFeedUrl;
  DateTime? get lastUpdateCheck => _lastUpdateCheck;
  bool get checkingUpdates => _checkingUpdates;
  UpdateCheckResult? get lastUpdateResult => _lastUpdateResult;
  UpdateInfo? get availableUpdate =>
      _lastUpdateResult?.status == UpdateCheckStatus.updateAvailable
          ? _lastUpdateResult?.update
          : null;

  List<Pet> get pets => List.unmodifiable(_pets);
  List<Medication> get medications => List.unmodifiable(_medications);
  List<DoseLog> get doseLogs => List.unmodifiable(_doseLogs);
  List<VetVisit> get vetVisits => List.unmodifiable(_vetVisits);

  String get todayKey => DoseLog.formatDateKey(DateTime.now());

  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    _onboardingComplete = prefs.getBool(_kOnboardingKey) ?? false;
    final storedTheme = prefs.getString(_kThemeModeKey);
    _themeMode = switch (storedTheme) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    _ownerName = prefs.getString(_kOwnerNameKey) ?? '';
    _usePounds = prefs.getBool(_kUsePoundsKey) ?? true;
    _autoCheckUpdates = prefs.getBool(_kAutoCheckUpdatesKey) ?? true;
    _includePreReleases = prefs.getBool(_kIncludePreReleasesKey) ?? true;
    _githubUpdateToken = prefs.getString(_kGithubTokenKey) ?? '';
    _customUpdateFeedUrl = prefs.getString(_kCustomFeedUrlKey) ?? '';
    final lastIso = prefs.getString(_kLastUpdateCheckKey);
    _lastUpdateCheck = lastIso != null ? DateTime.tryParse(lastIso) : null;
    await reloadAll();
    _isInitialized = true;
    notifyListeners();
  }

  Future<void> setOwnerProfile({
    required String name,
    required bool usePounds,
  }) async {
    _ownerName = name.trim();
    _usePounds = usePounds;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kOwnerNameKey, _ownerName);
    await prefs.setBool(_kUsePoundsKey, _usePounds);
    notifyListeners();
  }

  Future<void> setAutoCheckUpdates(bool enabled) async {
    _autoCheckUpdates = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kAutoCheckUpdatesKey, enabled);
    notifyListeners();
  }

  Future<void> setIncludePreReleases(bool enabled) async {
    _includePreReleases = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kIncludePreReleasesKey, enabled);
    notifyListeners();
  }

  Future<void> setUpdateSource({
    required String githubToken,
    required String customFeedUrl,
  }) async {
    _githubUpdateToken = githubToken.trim();
    _customUpdateFeedUrl = customFeedUrl.trim();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kGithubTokenKey, _githubUpdateToken);
    await prefs.setString(_kCustomFeedUrlKey, _customUpdateFeedUrl);
    notifyListeners();
  }

  /// Checks for a newer APK release. When [respectCooldown] is true (used on
  /// app launch), skips the network request if already checked in the last 6 hours.
  Future<UpdateCheckResult?> checkForUpdates({
    bool respectCooldown = false,
  }) async {
    if (_checkingUpdates) return _lastUpdateResult;
    if (respectCooldown && _lastUpdateCheck != null) {
      final elapsed = DateTime.now().difference(_lastUpdateCheck!);
      if (elapsed < const Duration(hours: 6)) {
        return null;
      }
    }

    _checkingUpdates = true;
    notifyListeners();
    try {
      final result = await _updateService.checkForUpdates(
        githubToken: _githubUpdateToken,
        customFeedUrl: _customUpdateFeedUrl,
        includePreReleases: _includePreReleases,
      );
      _lastUpdateResult = result;
      _lastUpdateCheck = result.checkedAt;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _kLastUpdateCheckKey,
        result.checkedAt.toIso8601String(),
      );
      return result;
    } finally {
      _checkingUpdates = false;
      notifyListeners();
    }
  }

  Future<String> downloadAndInstallUpdate(
    UpdateInfo update, {
    void Function(int received, int total)? onProgress,
  }) {
    return _updateService.downloadAndInstallApk(
      update: update,
      githubToken: _githubUpdateToken,
      onProgress: onProgress,
    );
  }

  Future<void> reloadAll() async {
    _pets = await _db.getPets();
    _medications = await _db.getMedications();
    _doseLogs = await _db.getDoseLogs(limit: 500);
    _vetVisits = await _db.getVetVisits();
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kThemeModeKey, mode.name);
    notifyListeners();
  }

  Future<void> completeOnboarding({
    bool loadSampleData = false,
    String? ownerName,
    bool? usePounds,
    bool? autoCheckUpdates,
    Pet? firstPet,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    if (ownerName != null) {
      _ownerName = ownerName.trim();
      await prefs.setString(_kOwnerNameKey, _ownerName);
    }
    if (usePounds != null) {
      _usePounds = usePounds;
      await prefs.setBool(_kUsePoundsKey, _usePounds);
    }
    if (autoCheckUpdates != null) {
      _autoCheckUpdates = autoCheckUpdates;
      await prefs.setBool(_kAutoCheckUpdatesKey, _autoCheckUpdates);
    }
    if (firstPet != null) {
      final toSave = firstPet.id.isEmpty ? firstPet.copyWith(id: _uuid.v4()) : firstPet;
      await _db.upsertPet(toSave);
      await reloadAll();
    } else if (loadSampleData && _pets.isEmpty) {
      await loadDemoData();
    }
    _onboardingComplete = true;
    await prefs.setBool(_kOnboardingKey, true);
    notifyListeners();
  }

  Future<void> reopenOnboarding() async {
    _onboardingComplete = false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kOnboardingKey, false);
    notifyListeners();
  }

  Future<void> loadDemoData() async {
    final bundle = buildSampleData();
    for (final pet in bundle.pets) {
      await _db.upsertPet(pet);
    }
    for (final med in bundle.medications) {
      await _db.upsertMedication(med);
    }
    for (final log in bundle.doseLogs) {
      await _db.insertDoseLog(log);
    }
    for (final visit in bundle.vetVisits) {
      await _db.upsertVetVisit(visit);
    }
    await reloadAll();
  }

  Future<void> resetAllData() async {
    await _db.clearAllData();
    await reloadAll();
  }

  // ---- Lookups & Analytics ----
  Pet? petById(String id) {
    for (final p in _pets) {
      if (p.id == id) return p;
    }
    return null;
  }

  Medication? medicationById(String id) {
    for (final m in _medications) {
      if (m.id == id) return m;
    }
    return null;
  }

  List<Medication> medicationsForPet(String petId) =>
      _medications.where((m) => m.petId == petId).toList();

  List<VetVisit> visitsForPet(String petId) =>
      _vetVisits.where((v) => v.petId == petId).toList();

  List<DoseLog> doseLogsForPet(String petId) =>
      _doseLogs.where((l) => l.petId == petId).toList();

  List<Medication> get lowRefillMedications =>
      _medications.where((m) => m.isLowRefill).toList();

  List<VetVisit> get upcomingVisits =>
      _vetVisits.where((v) => v.isUpcoming).toList()
        ..sort((a, b) => a.dateTime.compareTo(b.dateTime));

  List<VetVisit> get pastVisits =>
      _vetVisits.where((v) => !v.isUpcoming).toList()
        ..sort((a, b) => b.dateTime.compareTo(a.dateTime));

  List<TodayDoseItem> get todaySchedule {
    final key = todayKey;
    final items = <TodayDoseItem>[];
    for (final med in _medications) {
      if (!med.isDueToday) continue;
      final pet = petById(med.petId);
      if (pet == null) continue;
      final slots = med.scheduleTimes.isEmpty ? ['08:00'] : med.scheduleTimes;
      for (final slot in slots) {
        DoseLog? existing;
        for (final log in _doseLogs) {
          if (log.medicationId == med.id &&
              log.dateKey == key &&
              log.scheduledSlot == slot) {
            existing = log;
            break;
          }
        }
        items.add(TodayDoseItem(
          pet: pet,
          medication: med,
          scheduledSlot: slot,
          log: existing,
        ));
      }
    }
    items.sort((a, b) {
      final cmp = a.scheduledSlot.compareTo(b.scheduledSlot);
      if (cmp != 0) return cmp;
      return a.pet.name.compareTo(b.pet.name);
    });
    return items;
  }

  int get todayGivenCount => todaySchedule.where((i) => i.isGiven).length;
  int get todayTotalCount => todaySchedule.length;

  double get todayAdherence {
    final total = todayTotalCount;
    if (total == 0) return 1.0;
    return todayGivenCount / total;
  }

  /// Checks if a medicine name overlaps with any of the pet's allergies or Do Not Give items.
  List<String> safetyMatchesForMedication(Pet? pet, String medName) {
    if (pet == null) return const [];
    final q = medName.trim().toLowerCase();
    if (q.length < 3) return const [];
    final matches = <String>[];
    for (final a in pet.allergies) {
      final norm = a.trim().toLowerCase();
      if (norm.length >= 3 && (q.contains(norm) || norm.contains(q))) {
        matches.add('Allergy: $a');
      }
    }
    for (final d in pet.doNotGive) {
      final norm = d.trim().toLowerCase();
      if (norm.length >= 3 && (q.contains(norm) || norm.contains(q))) {
        matches.add('Do Not Give: $d');
      }
    }
    return matches;
  }

  // ---- CRUD: Pets ----
  Future<Pet> savePet(Pet pet) async {
    final toSave = pet.id.isEmpty ? pet.copyWith(id: _uuid.v4()) : pet;
    await _db.upsertPet(toSave);
    await reloadAll();
    return toSave;
  }

  Future<void> deletePet(String id) async {
    await _db.deletePet(id);
    await reloadAll();
  }

  // ---- CRUD: Medications ----
  Future<Medication> saveMedication(Medication med) async {
    final toSave = med.id.isEmpty ? med.copyWith(id: _uuid.v4()) : med;
    await _db.upsertMedication(toSave);
    await reloadAll();
    return toSave;
  }

  Future<void> deleteMedication(String id) async {
    await _db.deleteMedication(id);
    await reloadAll();
  }

  // ---- Dose Actions ----
  Future<void> toggleDoseGiven(TodayDoseItem item, {String note = ''}) async {
    if (item.isGiven) {
      await _db.deleteDoseLog(item.log!.id);
      if (item.medication.remainingDoses != null) {
        final updated = item.medication.copyWith(
          remainingDoses: item.medication.remainingDoses! + 1,
        );
        await _db.upsertMedication(updated);
      }
    } else {
      final log = DoseLog(
        id: _uuid.v4(),
        medicationId: item.medication.id,
        petId: item.pet.id,
        dateKey: todayKey,
        scheduledSlot: item.scheduledSlot,
        givenAt: DateTime.now(),
        note: note,
      );
      await _db.insertDoseLog(log);
      if (item.medication.remainingDoses != null &&
          item.medication.remainingDoses! > 0) {
        final next = (item.medication.remainingDoses! - 1).clamp(0.0, 99999.0);
        final updated = item.medication.copyWith(remainingDoses: next);
        await _db.upsertMedication(updated);
      }
    }
    await reloadAll();
  }

  Future<void> logAsNeededDose(Medication med, {String note = ''}) async {
    final now = DateTime.now();
    final slot =
        'PRN ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final log = DoseLog(
      id: _uuid.v4(),
      medicationId: med.id,
      petId: med.petId,
      dateKey: DoseLog.formatDateKey(now),
      scheduledSlot: slot,
      givenAt: now,
      note: note,
    );
    await _db.insertDoseLog(log);
    if (med.remainingDoses != null && med.remainingDoses! > 0) {
      final updated = med.copyWith(
        remainingDoses: (med.remainingDoses! - 1).clamp(0.0, 99999.0),
      );
      await _db.upsertMedication(updated);
    }
    await reloadAll();
  }

  // ---- CRUD: Vet Visits ----
  Future<VetVisit> saveVetVisit(VetVisit visit) async {
    final toSave = visit.id.isEmpty ? visit.copyWith(id: _uuid.v4()) : visit;
    await _db.upsertVetVisit(toSave);
    await reloadAll();
    return toSave;
  }

  Future<void> deleteVetVisit(String id) async {
    await _db.deleteVetVisit(id);
    await reloadAll();
  }

  Future<void> updateVisitStatus(VetVisit visit, VetVisitStatus status) async {
    await _db.upsertVetVisit(visit.copyWith(status: status));
    await reloadAll();
  }
}
