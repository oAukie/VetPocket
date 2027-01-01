import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../data/app_database.dart';
import '../data/sample_data.dart';
import '../models/care_log.dart';
import '../models/care_task.dart';
import '../models/dose_log.dart';
import '../models/expense_entry.dart';
import '../models/feeding_goal.dart';
import '../models/feeding_log.dart';
import '../models/food_supply.dart';
import '../models/medication.dart';
import '../models/pet.dart';
import '../models/pet_document.dart';
import '../models/routine_bundle.dart';
import '../models/symptom_log.dart';
import '../models/vaccination.dart';
import '../models/vet_contact.dart';
import '../models/vet_visit.dart';
import '../models/visit_prep_item.dart';
import '../models/water_log.dart';
import '../models/weight_log.dart';
import '../services/app_lock_service.dart';
import '../services/backup_service.dart';
import '../services/home_widget_service.dart';
import '../services/media_cleanup_service.dart';
import '../services/notification_service.dart';
import '../services/update_service.dart';
import '../theme/app_theme.dart';
import '../widgets/pet_avatar.dart';

class TodayDoseItem {
  final Pet pet;
  final Medication medication;
  final String scheduledSlot;
  final DoseLog? log;

  const TodayDoseItem({
    required this.pet,
    required this.medication,
    required this.scheduledSlot,
    this.log,
  });

  bool get isGiven => log != null && !log!.skipped;
  bool get isSkipped => log != null && log!.skipped;
  bool get isHandled => log != null;
}

class DosageAlert {
  final Medication medication;
  final double prescribedWeightKg;
  final double currentWeightKg;
  final double percentChange; // signed % change

  const DosageAlert({
    required this.medication,
    required this.prescribedWeightKg,
    required this.currentWeightKg,
    required this.percentChange,
  });

  String get message {
    final sign = percentChange >= 0 ? '+' : '';
    return '${medication.name}: weight shifted $sign${percentChange.toStringAsFixed(0)}% since prescribed — check dosage with vet';
  }
}

class NutritionAlert {
  final String petId;
  final String title;
  final String message;
  final String suggestedSymptomTag;

  const NutritionAlert({
    required this.petId,
    required this.title,
    required this.message,
    required this.suggestedSymptomTag,
  });
}

class WeeklyDigest {
  final int dosesGiven;
  final int dosesSkipped;
  final int mealsLogged;
  final int waterRefills;
  final int careEntries;
  final int upcomingVisitsCount;
  final int dueTasksCount;

  const WeeklyDigest({
    required this.dosesGiven,
    required this.dosesSkipped,
    required this.mealsLogged,
    required this.waterRefills,
    required this.careEntries,
    required this.upcomingVisitsCount,
    required this.dueTasksCount,
  });
}

class AppState extends ChangeNotifier {
  static const List<String> defaultTodayCardOrder = [
    'hero',
    'pet_switcher',
    'quick_actions',
    'routines',
    'food_water',
    'meds',
    'tasks',
    'digest',
    'alerts',
    'heatmap',
  ];

  static const String _kOnboardingKey = 'onboarding_complete_v1';
  static const String _kThemeModeKey = 'theme_mode_v1';
  static const String _kOwnerNameKey = 'owner_name_v1';
  static const String _kUsePoundsKey = 'use_pounds_v1';
  static const String _kRemindersEnabledKey = 'reminders_enabled_v1';
  static const String _kQuietStartHourKey = 'quiet_start_hour_v1';
  static const String _kQuietEndHourKey = 'quiet_end_hour_v1';
  static const String _kAutoCheckUpdatesKey = 'auto_check_updates_v1';
  static const String _kIncludePreReleasesKey = 'include_prereleases_v1';
  static const String _kGithubTokenKey = 'github_update_token_v1';
  static const String _kCustomFeedUrlKey = 'custom_update_feed_url_v1';
  static const String _kLastUpdateCheckKey = 'last_update_check_v1';
  static const String _kMonthlyBudgetKey = 'monthly_budget_v1';
  static const String _kBackupReminderDaysKey = 'backup_reminder_days_v1';
  static const String _kLastBackupAtKey = 'last_backup_at_v1';
  static const String _kAppLockEnabledKey = 'app_lock_enabled_v1';
  static const String _kAppLockSaltKey = 'app_lock_salt_v1';
  static const String _kAppLockHashKey = 'app_lock_hash_v1';
  static const String _kBiometricEnabledKey = 'biometric_enabled_v1';
  static const String _kAutoLockSecondsKey = 'auto_lock_seconds_v1';
  static const String _kTodayCardOrderKey = 'today_card_order_v1';
  static const String _kHiddenTodayCardsKey = 'hidden_today_cards_v1';
  static const String _kCompactDensityKey = 'compact_density_v1';
  static const String _kLastSeenVersionKey = 'last_seen_version_v1';
  static const _uuid = Uuid();

  final AppDatabase _db = AppDatabase.instance;
  final UpdateService _updateService = UpdateService();
  final NotificationService _notifications = NotificationService.instance;

  bool _isInitialized = false;
  bool _onboardingComplete = false;
  ThemeMode _themeMode = ThemeMode.system;
  String _ownerName = '';
  bool _usePounds = true;
  String? _activePetFilterId;
  bool _compactDensity = false;
  String _lastSeenVersion = '';

  // v0.1.1 reminders
  bool _remindersEnabled = true;
  int _quietStartHour = 22;
  int _quietEndHour = 7;

  // v0.3.6-beta budget, v0.4.0-beta backup/lock, v0.4.1-beta biometric/auto-lock
  double _monthlyBudget = 0.0;
  int _backupReminderDays = 30;
  DateTime? _lastBackupAt;
  bool _appLockEnabled = false;
  String _appLockSalt = '';
  String _appLockHash = '';
  bool _isLocked = false;
  bool _biometricEnabled = false;
  int _autoLockSeconds = -1; // -1 manual, 0 immediate, 60 = 1m, 300 = 5m
  DateTime? _pausedAt;

  // v0.5.0-beta customizable Today dashboard
  List<String> _todayCardOrder = List<String>.from(defaultTodayCardOrder);
  Set<String> _hiddenTodayCards = {};

  // Optimization fingerprints & caches
  String _lastWidgetFingerprint = '';
  String _lastNotifFingerprint = '';
  List<TodayDoseItem>? _cachedTodaySchedule;
  String? _cachedTodayKey;
  List<ExpenseEntry>? _cachedCombinedExpenses;
  List<DosageAlert>? _cachedDosageAlerts;
  List<NutritionAlert>? _cachedNutritionAlerts;
  String? _cachedNutritionHourKey;
  List<Vaccination>? _cachedOverdueVaccinations;
  String? _cachedOverdueVaxKey;

  // O(1) lookup maps rebuilt on collection updates
  Map<String, Pet> _petMap = const {};
  Map<String, Medication> _medMap = const {};
  Map<String, FeedingGoal> _feedingGoalMap = const {};
  Map<String, FoodSupply> _foodSupplyMap = const {};

  // Auto-update
  bool _autoCheckUpdates = true;
  bool _includePreReleases = true;
  String _githubUpdateToken = '';
  String _customUpdateFeedUrl = '';
  DateTime? _lastUpdateCheck;
  bool _checkingUpdates = false;
  UpdateCheckResult? _lastUpdateResult;

  // Data collections
  List<Pet> _pets = [];
  List<Medication> _medications = [];
  List<DoseLog> _doseLogs = [];
  List<VetVisit> _vetVisits = [];
  List<Vaccination> _vaccinations = [];
  List<WeightLog> _weightLogs = [];
  List<SymptomLog> _symptomLogs = [];
  List<VisitPrepItem> _visitPrepItems = [];
  List<ExpenseEntry> _expenses = [];
  List<FeedingLog> _feedingLogs = [];
  List<WaterLog> _waterLogs = [];
  List<FoodSupply> _foodSupplies = [];
  List<FeedingGoal> _feedingGoals = [];
  List<CareLog> _careLogs = [];
  List<PetDocument> _documents = [];
  List<VetContact> _vetContacts = [];
  List<CareTask> _careTasks = [];
  List<RoutineBundle> _routineBundles = [];

  // Getters
  bool get isInitialized => _isInitialized;
  bool get onboardingComplete => _onboardingComplete;
  ThemeMode get themeMode => _themeMode;
  String get ownerName => _ownerName;
  bool get usePounds => _usePounds;
  String get weightUnitLabel => _usePounds ? 'lb' : 'kg';
  String? get activePetFilterId => _activePetFilterId;
  bool get compactDensity => _compactDensity;
  String get lastSeenVersion => _lastSeenVersion;
  bool get shouldShowWhatsNew =>
      _onboardingComplete && _lastSeenVersion != AppConstants.appVersion;

  Color? get activePetAccentColor {
    final id = _activePetFilterId;
    if (id == null) return null;
    final pet = petById(id);
    return pet?.color;
  }

  bool get remindersEnabled => _remindersEnabled;
  int get quietStartHour => _quietStartHour;
  int get quietEndHour => _quietEndHour;

  double get monthlyBudget => _monthlyBudget;
  int get backupReminderDays => _backupReminderDays;
  DateTime? get lastBackupAt => _lastBackupAt;
  bool get appLockEnabled => _appLockEnabled;
  bool get isLocked => _isLocked;
  bool get biometricEnabled => _biometricEnabled;
  int get autoLockSeconds => _autoLockSeconds;

  List<String> get todayCardOrder => List.unmodifiable(_todayCardOrder);
  Set<String> get hiddenTodayCards => Set.unmodifiable(_hiddenTodayCards);

  bool get isBackupOverdue {
    if (_backupReminderDays <= 0 || _pets.isEmpty) return false;
    if (_lastBackupAt == null) return true;
    return DateTime.now().difference(_lastBackupAt!).inDays >= _backupReminderDays;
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
  List<Vaccination> get vaccinations => List.unmodifiable(_vaccinations);
  List<WeightLog> get weightLogs => List.unmodifiable(_weightLogs);
  List<SymptomLog> get symptomLogs => List.unmodifiable(_symptomLogs);
  List<VisitPrepItem> get visitPrepItems => List.unmodifiable(_visitPrepItems);
  List<ExpenseEntry> get expenses => List.unmodifiable(_expenses);
  List<FeedingLog> get feedingLogs => List.unmodifiable(_feedingLogs);
  List<WaterLog> get waterLogs => List.unmodifiable(_waterLogs);
  List<FoodSupply> get foodSupplies => List.unmodifiable(_foodSupplies);
  List<FeedingGoal> get feedingGoals => List.unmodifiable(_feedingGoals);
  List<CareLog> get careLogs => List.unmodifiable(_careLogs);
  List<PetDocument> get documents => List.unmodifiable(_documents);
  List<VetContact> get vetContacts => List.unmodifiable(_vetContacts);
  List<CareTask> get careTasks => List.unmodifiable(_careTasks);
  List<RoutineBundle> get routineBundles => List.unmodifiable(_routineBundles);

  String get todayKey => DoseLog.formatDateKey(DateTime.now());

  void _invalidateCaches() {
    _cachedTodaySchedule = null;
    _cachedTodayKey = null;
    _cachedCombinedExpenses = null;
    _cachedDosageAlerts = null;
    _cachedNutritionAlerts = null;
    _cachedNutritionHourKey = null;
    _cachedOverdueVaccinations = null;
    _cachedOverdueVaxKey = null;
  }

  void _rebuildLookupMaps() {
    _petMap = {for (final p in _pets) p.id: p};
    _medMap = {for (final m in _medications) m.id: m};
    _feedingGoalMap = {for (final g in _feedingGoals) g.petId: g};
    _foodSupplyMap = {for (final s in _foodSupplies) s.id: s};
  }

  void setActivePetFilter(String? petId) {
    if (_activePetFilterId == petId) return;
    _activePetFilterId = petId;
    notifyListeners();
  }

  // Weight conversion helpers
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
    _remindersEnabled = prefs.getBool(_kRemindersEnabledKey) ?? true;
    _quietStartHour = prefs.getInt(_kQuietStartHourKey) ?? 22;
    _quietEndHour = prefs.getInt(_kQuietEndHourKey) ?? 7;
    _monthlyBudget = prefs.getDouble(_kMonthlyBudgetKey) ?? 0.0;
    _backupReminderDays = prefs.getInt(_kBackupReminderDaysKey) ?? 30;
    final lastBackupIso = prefs.getString(_kLastBackupAtKey);
    _lastBackupAt = lastBackupIso != null ? DateTime.tryParse(lastBackupIso) : null;
    _appLockEnabled = prefs.getBool(_kAppLockEnabledKey) ?? false;
    _appLockSalt = prefs.getString(_kAppLockSaltKey) ?? '';
    _appLockHash = prefs.getString(_kAppLockHashKey) ?? '';
    _biometricEnabled = prefs.getBool(_kBiometricEnabledKey) ?? false;
    _autoLockSeconds = prefs.getInt(_kAutoLockSecondsKey) ?? -1;
    _isLocked = _appLockEnabled && _appLockSalt.isNotEmpty && _appLockHash.isNotEmpty;
    final savedOrder = prefs.getStringList(_kTodayCardOrderKey);
    if (savedOrder != null && savedOrder.isNotEmpty) {
      final merged = savedOrder
          .where((id) => defaultTodayCardOrder.contains(id))
          .toList();
      for (final id in defaultTodayCardOrder) {
        if (!merged.contains(id)) merged.add(id);
      }
      _todayCardOrder = merged;
    }
    final savedHidden = prefs.getStringList(_kHiddenTodayCardsKey);
    if (savedHidden != null) {
      _hiddenTodayCards = savedHidden.toSet();
    }
    _compactDensity = prefs.getBool(_kCompactDensityKey) ?? false;
    _lastSeenVersion = prefs.getString(_kLastSeenVersionKey) ?? '';
    _autoCheckUpdates = prefs.getBool(_kAutoCheckUpdatesKey) ?? true;
    _includePreReleases = prefs.getBool(_kIncludePreReleasesKey) ?? true;
    _githubUpdateToken = prefs.getString(_kGithubTokenKey) ?? '';
    _customUpdateFeedUrl = prefs.getString(_kCustomFeedUrlKey) ?? '';
    final lastIso = prefs.getString(_kLastUpdateCheckKey);
    _lastUpdateCheck = lastIso != null ? DateTime.tryParse(lastIso) : null;
    _notifications.setActionHandler(_handleNotificationAction);
    await reloadAll();
    await _notifications.initialize();
    _isInitialized = true;
    notifyListeners();
  }

  Future<void> _handleNotificationAction({
    required String actionId,
    required String payload,
  }) async {
    final parts = payload.split('|');
    if (parts.isEmpty) return;
    if (actionId == NotificationService.actionSnooze30) {
      await _notifications.scheduleSnooze(
        title: 'VetPocket Snoozed Reminder',
        body: 'Time to check on your pet!',
        payload: payload,
      );
      return;
    }
    if (actionId == NotificationService.actionMarkGiven &&
        parts.first == 'dose' &&
        parts.length >= 4) {
      final medId = parts[1];
      final slot = parts[3];
      for (final item in todaySchedule) {
        if (item.medication.id == medId &&
            item.scheduledSlot == slot &&
            !item.isHandled) {
          await toggleDoseGiven(item, note: 'Marked from notification');
          break;
        }
      }
      return;
    }
    if (actionId == NotificationService.actionMarkFed &&
        parts.first == 'meal' &&
        parts.length >= 2) {
      final petId = parts[1];
      final last = lastFeedingForPet(petId);
      if (last != null) {
        await repeatLastMeal(petId);
      } else {
        await saveFeedingLog(FeedingLog(
          id: '',
          petId: petId,
          mealType: MealType.other,
          foodName: 'Meal',
          amount: 1,
          unit: 'serving',
          fedAt: DateTime.now(),
          notes: 'Marked from notification',
        ));
      }
    }
  }

  Future<void> _syncNotificationsSafe({bool force = false}) async {
    final fp = [
      _remindersEnabled,
      _quietStartHour,
      _quietEndHour,
      _pets.map((p) => '${p.id}:${p.notificationsMuted}:${p.name}').join(','),
      _medications
          .map((m) =>
              '${m.id}:${m.status.name}:${m.scheduleTimes.join('/')}:${m.remainingDoses}:${m.weekdays.join('/')}:${m.intervalDays}')
          .join(','),
      _vetVisits.map((v) => '${v.id}:${v.status.name}:${v.dateTime.millisecondsSinceEpoch}').join(','),
      _feedingGoals.map((g) => '${g.petId}:${g.mealReminderTimes.join('/')}').join(','),
    ].join('|');
    if (!force && fp == _lastNotifFingerprint) return;
    _lastNotifFingerprint = fp;
    try {
      await _notifications.syncReminders(
        enabled: _remindersEnabled,
        quietStartHour: _quietStartHour,
        quietEndHour: _quietEndHour,
        pets: _pets,
        medications: _medications,
        visits: _vetVisits,
        feedingGoals: _feedingGoals,
      );
    } catch (_) {}
  }

  Future<void> _syncWidgetSafe({bool force = false}) async {
    try {
      final schedule = todaySchedule;
      final handled = schedule.where((i) => i.isHandled).length;
      final pending = schedule.where((i) => !i.isHandled).toList();
      final progressPercent = schedule.isEmpty
          ? (todayFeedings.isNotEmpty || todayWaterRefills.isNotEmpty ? 100 : 0)
          : ((handled / schedule.length) * 100).round().clamp(0, 100);
      final nextDosePart = pending.isNotEmpty
          ? '${pending.first.scheduledSlot} ${pending.first.pet.name} (${pending.first.medication.name})'
          : '';
      String nextMealPart = '';
      for (final g in _feedingGoals) {
        if (g.mealReminderTimes.isNotEmpty) {
          final petName = petById(g.petId)?.name ?? 'Pet';
          nextMealPart = '$petName meal ${g.mealReminderTimes.first}';
          break;
        }
      }
      final nextItem = [
        if (nextDosePart.isNotEmpty) 'Dose: $nextDosePart',
        if (nextMealPart.isNotEmpty) nextMealPart,
      ].isNotEmpty
          ? [
              if (nextDosePart.isNotEmpty) 'Dose: $nextDosePart',
              if (nextMealPart.isNotEmpty) nextMealPart,
            ].join(' • ')
          : (upcomingVisits.isNotEmpty
              ? 'Visit: ${upcomingVisits.first.reason.isEmpty ? "Vet Visit" : upcomingVisits.first.reason}'
              : 'All caught up!');
      final title =
          _ownerName.isNotEmpty ? "$_ownerName's VetPocket" : 'VetPocket Today';
      final dosesSummary = '$handled/${schedule.length} doses • $progressPercent%';
      final mealsSummary =
          '${todayFeedings.length} meals • ${todayWaterRefills.length} water';
      final fp = '$title|$dosesSummary|$mealsSummary|$nextItem|$progressPercent';
      if (!force && fp == _lastWidgetFingerprint) return;
      _lastWidgetFingerprint = fp;
      final now = DateTime.now();
      final hh = now.hour > 12 ? now.hour - 12 : (now.hour == 0 ? 12 : now.hour);
      final mm = now.minute.toString().padLeft(2, '0');
      final ampm = now.hour >= 12 ? 'PM' : 'AM';
      await HomeWidgetService.updateSummary(
        title: title,
        dosesSummary: dosesSummary,
        mealsSummary: mealsSummary,
        nextItem: nextItem,
        updatedAt: 'Updated $hh:$mm $ampm',
        progressPercent: progressPercent,
      );
    } catch (_) {}
  }

  Future<void> reloadAll() async {
    final results = await Future.wait<dynamic>([
      _db.getPets(),
      _db.getMedications(),
      _db.getDoseLogs(limit: 1000),
      _db.getVetVisits(),
      _db.getVaccinations(),
      _db.getWeightLogs(),
      _db.getSymptomLogs(),
      _db.getVisitPrepItems(),
      _db.getExpenses(),
      _db.getFeedingLogs(),
      _db.getWaterLogs(),
      _db.getFoodSupplies(),
      _db.getFeedingGoals(),
      _db.getCareLogs(),
      _db.getPetDocuments(),
      _db.getVetContacts(),
      _db.getCareTasks(),
      _db.getRoutineBundles(),
    ]);
    _pets = results[0] as List<Pet>;
    _medications = results[1] as List<Medication>;
    _doseLogs = results[2] as List<DoseLog>;
    _vetVisits = results[3] as List<VetVisit>;
    _vaccinations = results[4] as List<Vaccination>;
    _weightLogs = results[5] as List<WeightLog>;
    _symptomLogs = results[6] as List<SymptomLog>;
    _visitPrepItems = results[7] as List<VisitPrepItem>;
    _expenses = results[8] as List<ExpenseEntry>;
    _feedingLogs = results[9] as List<FeedingLog>;
    _waterLogs = results[10] as List<WaterLog>;
    _foodSupplies = results[11] as List<FoodSupply>;
    _feedingGoals = results[12] as List<FeedingGoal>;
    _careLogs = results[13] as List<CareLog>;
    _documents = results[14] as List<PetDocument>;
    _vetContacts = results[15] as List<VetContact>;
    _careTasks = results[16] as List<CareTask>;
    _routineBundles = results[17] as List<RoutineBundle>;
    if (_activePetFilterId != null &&
        !_pets.any((p) => p.id == _activePetFilterId)) {
      _activePetFilterId = null;
    }
    _rebuildLookupMaps();
    _invalidateCaches();
    notifyListeners();
    await _syncWidgetSafe();
  }

  // ---- Preferences ----
  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kThemeModeKey, mode.name);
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

  Future<void> setReminderSettings({
    required bool enabled,
    int? quietStartHour,
    int? quietEndHour,
  }) async {
    _remindersEnabled = enabled;
    if (quietStartHour != null) _quietStartHour = quietStartHour;
    if (quietEndHour != null) _quietEndHour = quietEndHour;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kRemindersEnabledKey, _remindersEnabled);
    await prefs.setInt(_kQuietStartHourKey, _quietStartHour);
    await prefs.setInt(_kQuietEndHourKey, _quietEndHour);
    if (_remindersEnabled) {
      await _notifications.requestPermission();
    }
    await _syncNotificationsSafe();
    notifyListeners();
  }

  Future<void> sendTestReminder() => _notifications.showTestNotification();

  // ---- Auto-Update ----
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

  Future<UpdateCheckResult?> checkForUpdates({bool respectCooldown = false}) async {
    if (_checkingUpdates) return _lastUpdateResult;
    if (respectCooldown && _lastUpdateCheck != null) {
      if (DateTime.now().difference(_lastUpdateCheck!) < const Duration(hours: 6)) {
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
      await prefs.setString(_kLastUpdateCheckKey, result.checkedAt.toIso8601String());
      return result;
    } finally {
      _checkingUpdates = false;
      notifyListeners();
    }
  }

  Future<String> downloadAndInstallUpdate(
    UpdateInfo update, {
    void Function(int received, int total)? onProgress,
  }) =>
      _updateService.downloadAndInstallApk(
        update: update,
        githubToken: _githubUpdateToken,
        onProgress: onProgress,
      );

  // ---- Onboarding ----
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
      if (toSave.weightKg != null) {
        await _db.upsertWeightLog(WeightLog(
          id: _uuid.v4(),
          petId: toSave.id,
          weightKg: toSave.weightKg!,
          recordedAt: DateTime.now(),
          note: 'Initial weight',
        ));
      }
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
    await _db.restoreRecordsAtomic(
      replaceExisting: false,
      pets: bundle.pets,
      medications: bundle.medications,
      doseLogs: bundle.doseLogs,
      vetVisits: bundle.vetVisits,
    );
    await reloadAll();
    await _syncNotificationsSafe();
  }

  Future<void> resetAllData() async {
    await _db.clearAllData();
    await reloadAll();
    await _syncNotificationsSafe();
  }

  // ---- Lookups & Computed Health Metrics ----
  Pet? petById(String id) => _petMap[id];

  Medication? medicationById(String id) => _medMap[id];

  List<Medication> medicationsForPet(String petId) =>
      _medications.where((m) => m.petId == petId).toList();

  List<VetVisit> visitsForPet(String petId) =>
      _vetVisits.where((v) => v.petId == petId).toList();

  List<DoseLog> doseLogsForPet(String petId) =>
      _doseLogs.where((l) => l.petId == petId).toList();

  List<Vaccination> vaccinationsForPet(String petId) =>
      _vaccinations.where((v) => v.petId == petId).toList();

  List<WeightLog> weightLogsForPet(String petId) =>
      _weightLogs.where((w) => w.petId == petId).toList()
        ..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));

  List<SymptomLog> symptomLogsForPet(String petId) =>
      _symptomLogs.where((s) => s.petId == petId).toList()
        ..sort((a, b) => b.recordedAt.compareTo(a.recordedAt));

  List<VisitPrepItem> prepItemsForVisit(String visitId) =>
      _visitPrepItems.where((i) => i.visitId == visitId).toList();

  List<Medication> get lowRefillMedications =>
      _medications.where((m) => m.isLowRefill).toList();

  List<Vaccination> get overdueVaccinations {
    final key = todayKey;
    final cached = _cachedOverdueVaccinations;
    if (cached != null && _cachedOverdueVaxKey == key) return cached;
    _cachedOverdueVaxKey = key;
    _cachedOverdueVaccinations = List.unmodifiable(
      _vaccinations.where((v) => v.isOverdue || v.isDueSoon),
    );
    return _cachedOverdueVaccinations!;
  }

  List<VetVisit> get upcomingVisits =>
      _vetVisits.where((v) => v.isUpcoming).toList()
        ..sort((a, b) => a.dateTime.compareTo(b.dateTime));

  List<VetVisit> get pastVisits =>
      _vetVisits.where((v) => !v.isUpcoming).toList()
        ..sort((a, b) => b.dateTime.compareTo(a.dateTime));

  /// Latest known weight in kg for a pet (from weight logs or pet profile).
  double? currentWeightKgForPet(Pet pet) {
    final logs = weightLogsForPet(pet.id);
    if (logs.isNotEmpty) return logs.last.weightKg;
    return pet.weightKg;
  }

  /// Weight-Change Dosage Alert (v0.1.2): flags active medications if a pet's
  /// current weight shifted >= 10% compared to when the medicine was prescribed.
  static List<DosageAlert> computeDosageAlerts({
    required double? currentWeightKg,
    required List<Medication> medications,
  }) {
    if (currentWeightKg == null || currentWeightKg <= 0) return const [];
    final alerts = <DosageAlert>[];
    for (final m in medications) {
      if (!m.isActive) continue;
      final base = m.prescribedWeightKg;
      if (base == null || base <= 0) continue;
      final pct = ((currentWeightKg - base) / base) * 100.0;
      if (pct.abs() >= 10.0) {
        alerts.add(DosageAlert(
          medication: m,
          prescribedWeightKg: base,
          currentWeightKg: currentWeightKg,
          percentChange: pct,
        ));
      }
    }
    return alerts;
  }

  List<DosageAlert> dosageAlertsForPet(Pet pet) => computeDosageAlerts(
        currentWeightKg: currentWeightKgForPet(pet),
        medications: medicationsForPet(pet.id),
      );

  List<DosageAlert> get allDosageAlerts {
    final cached = _cachedDosageAlerts;
    if (cached != null) return cached;
    final out = <DosageAlert>[];
    for (final pet in _pets) {
      out.addAll(dosageAlertsForPet(pet));
    }
    _cachedDosageAlerts = List.unmodifiable(out);
    return _cachedDosageAlerts!;
  }

  /// Returns a map of dateKey -> logged dose count over the last [days] days
  /// (used for the v0.2.0 Dose Adherence Heatmap).
  Map<String, int> doseCountsByDay({int days = 28, String? petId}) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final result = <String, int>{};
    for (int i = days - 1; i >= 0; i--) {
      final d = today.subtract(Duration(days: i));
      result[DoseLog.formatDateKey(d)] = 0;
    }
    for (final log in _doseLogs) {
      if (petId != null && log.petId != petId) continue;
      if (result.containsKey(log.dateKey)) {
        result[log.dateKey] = (result[log.dateKey] ?? 0) + 1;
      }
    }
    return result;
  }

  /// Combined expense list merging explicit expense entries and vet visit costs (memoized).
  List<ExpenseEntry> get combinedExpenses {
    final cached = _cachedCombinedExpenses;
    if (cached != null) return cached;
    final items = <ExpenseEntry>[..._expenses];
    for (final v in _vetVisits) {
      if (v.cost != null && v.cost! > 0) {
        items.add(ExpenseEntry(
          id: 'visit-${v.id}',
          petId: v.petId,
          category: ExpenseCategory.vetVisit,
          title: v.reason.isEmpty ? 'Vet Visit' : v.reason,
          amount: v.cost!,
          date: v.dateTime,
          notes: v.clinicName,
        ));
      }
    }
    items.sort((a, b) => b.date.compareTo(a.date));
    _cachedCombinedExpenses = List.unmodifiable(items);
    return _cachedCombinedExpenses!;
  }

  double get totalSpending =>
      combinedExpenses.fold(0.0, (sum, e) => sum + e.amount);

  List<TodayDoseItem> get todaySchedule {
    final key = todayKey;
    if (_cachedTodaySchedule != null && _cachedTodayKey == key) {
      return _cachedTodaySchedule!;
    }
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
    _cachedTodayKey = key;
    _cachedTodaySchedule = List.unmodifiable(items);
    return _cachedTodaySchedule!;
  }

  int get todayGivenCount => todaySchedule.where((i) => i.isHandled).length;
  int get todayTotalCount => todaySchedule.length;

  double get todayAdherence {
    final total = todayTotalCount;
    if (total == 0) return 1.0;
    return todayGivenCount / total;
  }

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

  // ---- CRUD: Pets (with orphaned photo cleanup) ----
  Future<Pet> savePet(Pet pet) async {
    final old = pet.id.isNotEmpty ? petById(pet.id) : null;
    final toSave = pet.id.isEmpty ? pet.copyWith(id: _uuid.v4()) : pet;
    await _db.upsertPet(toSave);
    if (old != null && old.photoPath.isNotEmpty && old.photoPath != toSave.photoPath) {
      PetAvatar.invalidatePath(old.photoPath);
      await MediaCleanupService.deleteFileIfExists(old.photoPath);
    }
    if (toSave.photoPath.isNotEmpty) {
      PetAvatar.invalidatePath(toSave.photoPath);
    }
    _pets = await _db.getPets();
    _rebuildLookupMaps();
    _invalidateCaches();
    notifyListeners();
    await _syncNotificationsSafe();
    await _syncWidgetSafe();
    return toSave;
  }

  Future<void> deletePet(String id) async {
    final pet = petById(id);
    final filesToDelete = <String>[
      if (pet != null && pet.photoPath.isNotEmpty) pet.photoPath,
      ...symptomLogsForPet(id).map((s) => s.photoPath),
      ...documentsForPet(id).map((d) => d.filePath),
    ];
    await _db.deletePet(id);
    if (pet != null && pet.photoPath.isNotEmpty) {
      PetAvatar.invalidatePath(pet.photoPath);
    }
    await MediaCleanupService.deleteFilesIfExist(filesToDelete);
    await reloadAll();
    await _syncNotificationsSafe();
  }

  // ---- CRUD: Medications ----
  Future<Medication> saveMedication(Medication med) async {
    final toSave = med.id.isEmpty ? med.copyWith(id: _uuid.v4()) : med;
    await _db.upsertMedication(toSave);
    _medications = await _db.getMedications();
    _rebuildLookupMaps();
    _invalidateCaches();
    notifyListeners();
    await _syncNotificationsSafe();
    await _syncWidgetSafe();
    return toSave;
  }

  Future<void> deleteMedication(String id) async {
    await _db.deleteMedication(id);
    final res = await Future.wait<dynamic>([
      _db.getMedications(),
      _db.getDoseLogs(limit: 1000),
    ]);
    _medications = res[0] as List<Medication>;
    _doseLogs = res[1] as List<DoseLog>;
    _rebuildLookupMaps();
    _invalidateCaches();
    notifyListeners();
    await _syncNotificationsSafe();
    await _syncWidgetSafe();
  }

  // ---- Dose Actions (with Skip Today & Travel Time-Zone Shift) ----
  Future<void> toggleDoseGiven(TodayDoseItem item, {String note = ''}) async {
    if (item.isHandled) {
      final wasGiven = item.isGiven;
      await _db.deleteDoseLog(item.log!.id);
      if (wasGiven && item.medication.remainingDoses != null) {
        await _db.upsertMedication(
          item.medication.copyWith(
            remainingDoses: item.medication.remainingDoses! + 1,
          ),
        );
      }
    } else {
      await _db.insertDoseLog(DoseLog(
        id: _uuid.v4(),
        medicationId: item.medication.id,
        petId: item.pet.id,
        dateKey: todayKey,
        scheduledSlot: item.scheduledSlot,
        givenAt: DateTime.now(),
        note: note,
      ));
      if (item.medication.remainingDoses != null &&
          item.medication.remainingDoses! > 0) {
        await _db.upsertMedication(
          item.medication.copyWith(
            remainingDoses: (item.medication.remainingDoses! - 1).clamp(0.0, 99999.0),
          ),
        );
      }
    }
    final res = await Future.wait<dynamic>([
      _db.getDoseLogs(limit: 1000),
      _db.getMedications(),
    ]);
    _doseLogs = res[0] as List<DoseLog>;
    _medications = res[1] as List<Medication>;
    _rebuildLookupMaps();
    _invalidateCaches();
    notifyListeners();
    await _syncNotificationsSafe();
    await _syncWidgetSafe();
  }

  Future<void> skipDoseToday(TodayDoseItem item, {String reason = ''}) async {
    if (item.isGiven && item.medication.remainingDoses != null) {
      await _db.upsertMedication(
        item.medication.copyWith(
          remainingDoses: item.medication.remainingDoses! + 1,
        ),
      );
    }
    await _db.insertDoseLog(DoseLog(
      id: item.log?.id ?? _uuid.v4(),
      medicationId: item.medication.id,
      petId: item.pet.id,
      dateKey: todayKey,
      scheduledSlot: item.scheduledSlot,
      givenAt: DateTime.now(),
      skipped: true,
      skipReason: reason.trim(),
    ));
    final res = await Future.wait<dynamic>([
      _db.getDoseLogs(limit: 1000),
      _db.getMedications(),
    ]);
    _doseLogs = res[0] as List<DoseLog>;
    _medications = res[1] as List<Medication>;
    _rebuildLookupMaps();
    _invalidateCaches();
    notifyListeners();
    await _syncWidgetSafe();
  }

  Future<void> updateDoseLog(DoseLog log) async {
    await _db.insertDoseLog(log);
    _doseLogs = await _db.getDoseLogs(limit: 1000);
    _invalidateCaches();
    notifyListeners();
    await _syncWidgetSafe();
  }

  Future<void> deleteDoseLogById(String id) async {
    await _db.deleteDoseLog(id);
    _doseLogs = await _db.getDoseLogs(limit: 1000);
    _invalidateCaches();
    notifyListeners();
    await _syncWidgetSafe();
  }

  /// Shifts all active scheduled medication times by [deltaHours] (Travel Time-Zone Shift).
  Future<int> shiftAllMedicationTimes(int deltaHours) async {
    if (deltaHours == 0) return 0;
    final updated = <Medication>[];
    for (final med in _medications) {
      if (!med.isActive || med.frequency == 'As needed') continue;
      final newTimes = med.scheduleTimes.map((slot) {
        final parts = slot.split(':');
        if (parts.length != 2) return slot;
        final h = int.tryParse(parts[0]);
        final m = int.tryParse(parts[1]);
        if (h == null || m == null) return slot;
        final nextH = ((h + deltaHours) % 24 + 24) % 24;
        return '${nextH.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
      }).toList();
      updated.add(med.copyWith(scheduleTimes: newTimes));
    }
    if (updated.isNotEmpty) {
      await _db.upsertMedicationsBatch(updated);
      _medications = await _db.getMedications();
      _rebuildLookupMaps();
      _invalidateCaches();
      notifyListeners();
      await _syncNotificationsSafe(force: true);
      await _syncWidgetSafe(force: true);
    }
    return updated.length;
  }

  Future<void> logAsNeededDose(Medication med, {String note = ''}) async {
    final now = DateTime.now();
    final slot =
        'PRN ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    await _db.insertDoseLog(DoseLog(
      id: _uuid.v4(),
      medicationId: med.id,
      petId: med.petId,
      dateKey: DoseLog.formatDateKey(now),
      scheduledSlot: slot,
      givenAt: now,
      note: note,
    ));
    if (med.remainingDoses != null && med.remainingDoses! > 0) {
      await _db.upsertMedication(
        med.copyWith(remainingDoses: (med.remainingDoses! - 1).clamp(0.0, 99999.0)),
      );
    }
    final res = await Future.wait<dynamic>([
      _db.getDoseLogs(limit: 1000),
      _db.getMedications(),
    ]);
    _doseLogs = res[0] as List<DoseLog>;
    _medications = res[1] as List<Medication>;
    _rebuildLookupMaps();
    _invalidateCaches();
    notifyListeners();
    await _syncNotificationsSafe();
    await _syncWidgetSafe();
  }

  // ---- CRUD: Vet Visits ----
  Future<VetVisit> saveVetVisit(VetVisit visit) async {
    final toSave = visit.id.isEmpty ? visit.copyWith(id: _uuid.v4()) : visit;
    await _db.upsertVetVisit(toSave);
    _vetVisits = await _db.getVetVisits();
    _invalidateCaches();
    notifyListeners();
    await _syncNotificationsSafe();
    await _syncWidgetSafe();
    return toSave;
  }

  Future<void> deleteVetVisit(String id) async {
    await _db.deleteVetVisit(id);
    final res = await Future.wait<dynamic>([
      _db.getVetVisits(),
      _db.getVisitPrepItems(),
    ]);
    _vetVisits = res[0] as List<VetVisit>;
    _visitPrepItems = res[1] as List<VisitPrepItem>;
    _invalidateCaches();
    notifyListeners();
    await _syncNotificationsSafe();
    await _syncWidgetSafe();
  }

  Future<void> updateVisitStatus(VetVisit visit, VetVisitStatus status) async {
    await _db.upsertVetVisit(visit.copyWith(status: status));
    _vetVisits = await _db.getVetVisits();
    _invalidateCaches();
    notifyListeners();
    await _syncNotificationsSafe();
    await _syncWidgetSafe();
  }

  // ---- CRUD: Vaccinations (v0.1.2) ----
  Future<void> saveVaccination(Vaccination vaccine) async {
    final toSave = vaccine.id.isEmpty ? vaccine.copyWith(id: _uuid.v4()) : vaccine;
    await _db.upsertVaccination(toSave);
    _vaccinations = await _db.getVaccinations();
    _invalidateCaches();
    notifyListeners();
  }

  Future<void> deleteVaccination(String id) async {
    await _db.deleteVaccination(id);
    _vaccinations = await _db.getVaccinations();
    _invalidateCaches();
    notifyListeners();
  }

  // ---- CRUD: Weight Logs (v0.1.2) ----
  Future<void> saveWeightLog(WeightLog log) async {
    final toSave = log.id.isEmpty ? log.copyWith(id: _uuid.v4()) : log;
    await _db.upsertWeightLog(toSave);
    _weightLogs = await _db.getWeightLogs();
    // Keep pet's primary weight synced to the latest log
    final pet = petById(toSave.petId);
    if (pet != null) {
      final petLogs = weightLogsForPet(pet.id);
      if (petLogs.isNotEmpty) {
        await _db.upsertPet(pet.copyWith(weightKg: petLogs.last.weightKg));
        _pets = await _db.getPets();
        _rebuildLookupMaps();
      }
    }
    _invalidateCaches();
    notifyListeners();
  }

  Future<void> deleteWeightLog(String id) async {
    String? petId;
    for (final w in _weightLogs) {
      if (w.id == id) {
        petId = w.petId;
        break;
      }
    }
    await _db.deleteWeightLog(id);
    _weightLogs = await _db.getWeightLogs();
    // Keep pet's primary weight synced after deleting a log
    if (petId != null) {
      final pet = petById(petId);
      if (pet != null) {
        final petLogs = weightLogsForPet(petId);
        final updatedPet = petLogs.isNotEmpty
            ? pet.copyWith(weightKg: petLogs.last.weightKg)
            : pet.copyWith(clearWeight: true);
        await _db.upsertPet(updatedPet);
        _pets = await _db.getPets();
        _rebuildLookupMaps();
      }
    }
    _invalidateCaches();
    notifyListeners();
  }

  // ---- CRUD: Symptom Logs (v0.1.3) ----
  Future<void> saveSymptomLog(SymptomLog log) async {
    final toSave = log.id.isEmpty ? log.copyWith(id: _uuid.v4()) : log;
    await _db.upsertSymptomLog(toSave);
    _symptomLogs = await _db.getSymptomLogs();
    _invalidateCaches();
    notifyListeners();
  }

  Future<void> deleteSymptomLog(String id) async {
    await _db.deleteSymptomLog(id);
    _symptomLogs = await _db.getSymptomLogs();
    _invalidateCaches();
    notifyListeners();
  }

  // ---- CRUD: Visit Prep Checklist (v0.1.4) ----
  Future<void> saveVisitPrepItem(VisitPrepItem item) async {
    final toSave = item.id.isEmpty ? item.copyWith(id: _uuid.v4()) : item;
    await _db.upsertVisitPrepItem(toSave);
    _visitPrepItems = await _db.getVisitPrepItems();
    notifyListeners();
  }

  Future<void> deleteVisitPrepItem(String id) async {
    await _db.deleteVisitPrepItem(id);
    _visitPrepItems = await _db.getVisitPrepItems();
    notifyListeners();
  }

  /// Auto-populates a visit's prep checklist from overdue vaccines, low refills,
  /// weight-change dosage alerts, and recent 30-day symptoms (avoiding duplicates).
  Future<int> autoPopulatePrepChecklist(VetVisit visit) async {
    final pet = petById(visit.petId);
    if (pet == null) return 0;
    final existingTexts = prepItemsForVisit(visit.id)
        .map((i) => i.text.toLowerCase())
        .toSet();
    final now = DateTime.now();
    int added = 0;

    Future<void> addIfNew(String text, String sourceType) async {
      if (existingTexts.contains(text.toLowerCase())) return;
      existingTexts.add(text.toLowerCase());
      await _db.upsertVisitPrepItem(VisitPrepItem(
        id: _uuid.v4(),
        visitId: visit.id,
        text: text,
        sourceType: sourceType,
        createdAt: now,
      ));
      added++;
    }

    for (final v in vaccinationsForPet(pet.id)) {
      if (v.isOverdue || v.isDueSoon) {
        await addIfNew('${v.name} vaccine (${v.dueStatusLabel})', 'vaccine');
      }
    }
    for (final m in medicationsForPet(pet.id)) {
      if (m.isLowRefill) {
        await addIfNew('Refill ${m.name} (${m.remainingLabel})', 'refill');
      }
    }
    for (final a in dosageAlertsForPet(pet)) {
      await addIfNew(a.message, 'dosage');
    }
    final cutoff = now.subtract(const Duration(days: 30));
    for (final s in symptomLogsForPet(pet.id)) {
      if (s.recordedAt.isAfter(cutoff)) {
        final label = s.tags.isEmpty ? 'Symptom' : s.tags.join(', ');
        await addIfNew('Discuss $label (severity ${s.severity}/5)', 'symptom');
      }
    }
    for (final alert in computeNutritionAlerts(
      pet: pet,
      feedings: feedingLogsForPet(pet.id),
      waters: waterLogsForPet(pet.id),
    )) {
      await addIfNew('${alert.title}: ${alert.message}', 'symptom');
    }

    if (added > 0) {
      _visitPrepItems = await _db.getVisitPrepItems();
      notifyListeners();
    }
    return added;
  }

  // ---- CRUD: Expenses (v0.1.4) ----
  Future<void> saveExpense(ExpenseEntry entry) async {
    final toSave = entry.id.isEmpty ? entry.copyWith(id: _uuid.v4()) : entry;
    await _db.upsertExpense(toSave);
    _expenses = await _db.getExpenses();
    _invalidateCaches();
    notifyListeners();
  }

  Future<void> deleteExpense(String id) async {
    await _db.deleteExpense(id);
    _expenses = await _db.getExpenses();
    _invalidateCaches();
    notifyListeners();
  }

  // ---- Food, Water & Pantry Supplies (v0.2.1) ----
  List<FeedingLog> feedingLogsForPet(String petId) =>
      _feedingLogs.where((f) => f.petId == petId).toList();

  List<WaterLog> waterLogsForPet(String petId) =>
      _waterLogs.where((w) => w.petId == petId).toList();

  List<FoodSupply> foodSuppliesForPet(String petId) =>
      _foodSupplies.where((s) => s.petId.isEmpty || s.petId == petId).toList();

  List<FoodSupply> get lowFoodSupplies =>
      _foodSupplies.where((s) => s.isLow).toList();

  bool _isToday(DateTime dt) {
    final now = DateTime.now();
    return dt.year == now.year && dt.month == now.month && dt.day == now.day;
  }

  List<FeedingLog> get todayFeedings =>
      _feedingLogs.where((f) => _isToday(f.fedAt)).toList();

  List<WaterLog> get todayWaterRefills =>
      _waterLogs.where((w) => _isToday(w.loggedAt)).toList();

  FeedingLog? lastFeedingForPet(String petId) {
    for (final f in _feedingLogs) {
      if (f.petId == petId) return f;
    }
    return null;
  }

  FoodSupply? foodSupplyById(String id) => _foodSupplyMap[id];

  Future<void> saveFeedingLog(
    FeedingLog log, {
    bool deductFromSupply = true,
  }) async {
    final isNew = log.id.isEmpty;
    final toSave = isNew ? log.copyWith(id: _uuid.v4()) : log;
    await _db.upsertFeedingLog(toSave);

    // Auto-deduct stock only on new feedings linked to a supply with matching unit.
    bool deducted = false;
    if (isNew && deductFromSupply && toSave.supplyId.isNotEmpty) {
      final supply = foodSupplyById(toSave.supplyId);
      if (supply != null && supply.unit.toLowerCase() == toSave.unit.toLowerCase()) {
        final nextRem = (supply.remainingAmount - toSave.amount).clamp(0.0, 999999.0);
        await _db.upsertFoodSupply(supply.copyWith(remainingAmount: nextRem));
        deducted = true;
      }
    }
    if (deducted) {
      final res = await Future.wait<dynamic>([
        _db.getFeedingLogs(),
        _db.getFoodSupplies(),
      ]);
      _feedingLogs = res[0] as List<FeedingLog>;
      _foodSupplies = res[1] as List<FoodSupply>;
      _rebuildLookupMaps();
    } else {
      _feedingLogs = await _db.getFeedingLogs();
    }
    _invalidateCaches();
    notifyListeners();
    await _syncWidgetSafe();
  }

  Future<void> deleteFeedingLog(String id) async {
    await _db.deleteFeedingLog(id);
    _feedingLogs = await _db.getFeedingLogs();
    _invalidateCaches();
    notifyListeners();
    await _syncWidgetSafe();
  }

  Future<void> repeatLastMeal(String petId) async {
    final last = lastFeedingForPet(petId);
    if (last == null) return;
    await saveFeedingLog(last.copyWith(id: '', fedAt: DateTime.now()));
  }

  Future<void> saveWaterLog(WaterLog log) async {
    final toSave = log.id.isEmpty ? log.copyWith(id: _uuid.v4()) : log;
    await _db.upsertWaterLog(toSave);
    _waterLogs = await _db.getWaterLogs();
    _invalidateCaches();
    notifyListeners();
    await _syncWidgetSafe();
  }

  Future<void> deleteWaterLog(String id) async {
    await _db.deleteWaterLog(id);
    _waterLogs = await _db.getWaterLogs();
    _invalidateCaches();
    notifyListeners();
    await _syncWidgetSafe();
  }

  Future<void> saveFoodSupply(
    FoodSupply supply, {
    bool alsoLogExpense = false,
  }) async {
    final toSave = supply.id.isEmpty ? supply.copyWith(id: _uuid.v4()) : supply;
    await _db.upsertFoodSupply(toSave);
    bool loggedExpense = false;
    if (alsoLogExpense && toSave.bagCost != null && toSave.bagCost! > 0) {
      final expensePetId = toSave.petId.isNotEmpty
          ? toSave.petId
          : (_pets.isNotEmpty ? _pets.first.id : '');
      if (expensePetId.isNotEmpty) {
        await _db.upsertExpense(ExpenseEntry(
          id: _uuid.v4(),
          petId: expensePetId,
          category: ExpenseCategory.supplies,
          title: 'Food supply: ${toSave.name}',
          amount: toSave.bagCost!,
          date: DateTime.now(),
          notes: toSave.remainingLabel,
        ));
        loggedExpense = true;
      }
    }
    if (loggedExpense) {
      final res = await Future.wait<dynamic>([
        _db.getFoodSupplies(),
        _db.getExpenses(),
      ]);
      _foodSupplies = res[0] as List<FoodSupply>;
      _expenses = res[1] as List<ExpenseEntry>;
    } else {
      _foodSupplies = await _db.getFoodSupplies();
    }
    _rebuildLookupMaps();
    _invalidateCaches();
    notifyListeners();
  }

  Future<void> restockFoodSupply(
    FoodSupply supply, {
    double? amount,
    double? restockCost,
    bool alsoLogExpense = false,
  }) async {
    final newRem = amount ?? supply.totalAmount;
    final newTotal = newRem > supply.totalAmount ? newRem : supply.totalAmount;
    final updated = supply.copyWith(
      remainingAmount: newRem,
      totalAmount: newTotal,
      bagCost: restockCost ?? supply.bagCost,
      openedAt: DateTime.now(),
      lastRefilledAt: DateTime.now(),
    );
    await saveFoodSupply(updated, alsoLogExpense: alsoLogExpense);
  }

  Future<void> deleteFoodSupply(String id) async {
    await _db.deleteFoodSupply(id);
    _foodSupplies = await _db.getFoodSupplies();
    _rebuildLookupMaps();
    _invalidateCaches();
    notifyListeners();
  }

  // ---- Feeding Goals & Meal Reminders (v0.2.2) ----
  FeedingGoal feedingGoalForPet(String petId) =>
      _feedingGoalMap[petId] ?? FeedingGoal(petId: petId);

  double todayFoodAmountForPet(String petId, String unit) {
    final norm = unit.trim().toLowerCase();
    return _feedingLogs
        .where((f) =>
            f.petId == petId &&
            _isToday(f.fedAt) &&
            f.unit.trim().toLowerCase() == norm)
        .fold(0.0, (s, f) => s + f.amount);
  }

  int todayWaterCountForPet(String petId) =>
      _waterLogs.where((w) => w.petId == petId && _isToday(w.loggedAt)).length;

  Future<void> saveFeedingGoal(FeedingGoal goal) async {
    await _db.upsertFeedingGoal(goal);
    _feedingGoals = await _db.getFeedingGoals();
    _rebuildLookupMaps();
    _invalidateCaches();
    notifyListeners();
    await _syncNotificationsSafe();
    await _syncWidgetSafe();
  }

  // ---- Appetite & Hydration Shift Alerts (v0.2.3) ----
  static List<NutritionAlert> computeNutritionAlerts({
    required Pet pet,
    required List<FeedingLog> feedings,
    required List<WaterLog> waters,
    DateTime? nowOverride,
  }) {
    final now = nowOverride ?? DateTime.now();
    final alerts = <NutritionAlert>[];

    // 1. Any refused meal in the last 48 hours
    final recentCutoff = now.subtract(const Duration(hours: 48));
    final refused = feedings
        .where((f) =>
            f.appetite == AppetiteStatus.refused &&
            f.fedAt.isAfter(recentCutoff))
        .toList();
    if (refused.isNotEmpty) {
      alerts.add(NutritionAlert(
        petId: pet.id,
        title: '${pet.name} refused a meal',
        message:
            '${refused.length} refused meal${refused.length == 1 ? '' : 's'} in the last 48h (${refused.first.foodName}).',
        suggestedSymptomTag: 'Appetite change',
      ));
    }

    // 2. Compare today's feeding count against the prior 7-day average (when >= 3 prior active days)
    final todayStart = DateTime(now.year, now.month, now.day);
    final priorWeekStart = todayStart.subtract(const Duration(days: 7));
    final priorFeedings = feedings
        .where((f) => f.fedAt.isAfter(priorWeekStart) && f.fedAt.isBefore(todayStart))
        .toList();
    final priorActiveDays = priorFeedings
        .map((f) => DoseLog.formatDateKey(f.fedAt))
        .toSet()
        .length;
    if (priorActiveDays >= 3 && now.hour >= 18) {
      final avgPerDay = priorFeedings.length / priorActiveDays;
      final todayCount = feedings.where((f) => !f.fedAt.isBefore(todayStart)).length;
      if (avgPerDay > 0 && todayCount <= avgPerDay * 0.7) {
        alerts.add(NutritionAlert(
          petId: pet.id,
          title: 'Lower feeding count for ${pet.name}',
          message:
              'Logged $todayCount meal${todayCount == 1 ? '' : 's'} today vs. ${avgPerDay.toStringAsFixed(1)}/day avg.',
          suggestedSymptomTag: 'Appetite change',
        ));
      }
    }

    // 3. Water refill drop check (past 1 PM when 7-day average >= 1/day)
    final priorWaters = waters
        .where((w) => w.loggedAt.isAfter(priorWeekStart) && w.loggedAt.isBefore(todayStart))
        .toList();
    final priorWaterDays = priorWaters
        .map((w) => DoseLog.formatDateKey(w.loggedAt))
        .toSet()
        .length;
    final todayWater = waters.where((w) => !w.loggedAt.isBefore(todayStart)).length;
    if (priorWaterDays >= 3 && now.hour >= 13 && todayWater == 0) {
      alerts.add(NutritionAlert(
        petId: pet.id,
        title: 'No water refill logged for ${pet.name}',
        message: 'Check bowl freshness — usually refilled daily.',
        suggestedSymptomTag: 'Water change',
      ));
    }

    return alerts;
  }

  List<NutritionAlert> get allNutritionAlerts {
    final now = DateTime.now();
    final hourKey = '${todayKey}_${now.hour}';
    final cached = _cachedNutritionAlerts;
    if (cached != null && _cachedNutritionHourKey == hourKey) return cached;
    final out = <NutritionAlert>[];
    for (final pet in _pets) {
      out.addAll(computeNutritionAlerts(
        pet: pet,
        feedings: feedingLogsForPet(pet.id),
        waters: waterLogsForPet(pet.id),
        nowOverride: now,
      ));
    }
    _cachedNutritionHourKey = hourKey;
    _cachedNutritionAlerts = List.unmodifiable(out);
    return _cachedNutritionAlerts!;
  }

  // ---- Care & Habitat Maintenance Logs (v0.2.5) ----
  List<CareLog> careLogsForPet(String petId) =>
      _careLogs.where((c) => c.petId == petId).toList();

  Future<void> saveCareLog(CareLog log) async {
    final toSave = log.id.isEmpty ? log.copyWith(id: _uuid.v4()) : log;
    await _db.upsertCareLog(toSave);
    _careLogs = await _db.getCareLogs();
    notifyListeners();
  }

  Future<void> deleteCareLog(String id) async {
    await _db.deleteCareLog(id);
    _careLogs = await _db.getCareLogs();
    notifyListeners();
  }

  // ---- Per-Pet Mute Toggle (v0.3.3-beta) ----
  Future<void> togglePetNotificationsMuted(Pet pet) async {
    await _db.upsertPet(pet.copyWith(notificationsMuted: !pet.notificationsMuted));
    _pets = await _db.getPets();
    _rebuildLookupMaps();
    _invalidateCaches();
    notifyListeners();
    await _syncNotificationsSafe();
  }

  // ---- Offline Document Vault (v0.3.4-beta) ----
  List<PetDocument> documentsForPet(String petId) =>
      _documents.where((d) => d.petId == petId).toList();

  Future<PetDocument> saveDocument(PetDocument doc) async {
    final toSave = doc.id.isEmpty ? doc.copyWith(id: _uuid.v4()) : doc;
    await _db.upsertPetDocument(toSave);
    _documents = await _db.getPetDocuments();
    notifyListeners();
    return toSave;
  }

  Future<void> deleteDocument(String id) async {
    await _db.deletePetDocument(id);
    _documents = await _db.getPetDocuments();
    notifyListeners();
  }

  // ---- Monthly Budget & Spending (v0.3.6-beta) ----
  double get currentMonthSpending {
    final now = DateTime.now();
    return combinedExpenses
        .where((e) => e.date.year == now.year && e.date.month == now.month)
        .fold(0.0, (sum, e) => sum + e.amount);
  }

  Future<void> setMonthlyBudget(double amount) async {
    _monthlyBudget = amount < 0 ? 0.0 : amount;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_kMonthlyBudgetKey, _monthlyBudget);
    notifyListeners();
  }

  // ---- Auto-Backup Reminders (v0.4.0-beta) ----
  Future<void> setBackupReminderDays(int days) async {
    _backupReminderDays = days < 0 ? 0 : days;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kBackupReminderDaysKey, _backupReminderDays);
    notifyListeners();
  }

  Future<void> markBackupCompleted() async {
    _lastBackupAt = DateTime.now();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLastBackupAtKey, _lastBackupAt!.toIso8601String());
    notifyListeners();
  }

  // ---- Offline PIN App Lock (v0.4.0-beta) ----
  Future<void> enableAppLock(String pin) async {
    final salt = AppLockService.generateSalt();
    final hash = AppLockService.hashPin(pin, salt);
    _appLockSalt = salt;
    _appLockHash = hash;
    _appLockEnabled = true;
    _isLocked = false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kAppLockSaltKey, salt);
    await prefs.setString(_kAppLockHashKey, hash);
    await prefs.setBool(_kAppLockEnabledKey, true);
    notifyListeners();
  }

  Future<void> disableAppLock() async {
    _appLockEnabled = false;
    _appLockSalt = '';
    _appLockHash = '';
    _isLocked = false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kAppLockEnabledKey, false);
    await prefs.remove(_kAppLockSaltKey);
    await prefs.remove(_kAppLockHashKey);
    notifyListeners();
  }

  bool verifyAndUnlock(String pin) {
    final ok = AppLockService.verifyPin(
      pin: pin,
      salt: _appLockSalt,
      expectedHash: _appLockHash,
    );
    if (ok && _isLocked) {
      _isLocked = false;
      notifyListeners();
    }
    return ok;
  }

  void lockNow() {
    if (_appLockEnabled && !_isLocked) {
      _isLocked = true;
      notifyListeners();
    }
  }

  void unlockAfterBiometric() {
    if (_isLocked) {
      _isLocked = false;
      notifyListeners();
    }
  }

  // ---- Biometric Unlock & Auto-Lock Timer (v0.4.1-beta) ----
  Future<void> setBiometricEnabled(bool enabled) async {
    _biometricEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kBiometricEnabledKey, enabled);
    notifyListeners();
  }

  Future<void> setAutoLockSeconds(int seconds) async {
    _autoLockSeconds = seconds;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kAutoLockSecondsKey, seconds);
    notifyListeners();
  }

  void markAppPaused() {
    if (_appLockEnabled && _autoLockSeconds >= 0) {
      _pausedAt = DateTime.now();
    }
  }

  void checkAutoLockOnResume() {
    if (!_appLockEnabled || _isLocked || _autoLockSeconds < 0) return;
    final paused = _pausedAt;
    _pausedAt = null;
    if (paused == null) return;
    final elapsed = DateTime.now().difference(paused).inSeconds;
    if (elapsed >= _autoLockSeconds) {
      _isLocked = true;
      notifyListeners();
    }
  }

  // ---- Customizable Today Dashboard (v0.5.0-beta) ----
  Future<void> setTodayLayout({
    required List<String> order,
    required Set<String> hidden,
  }) async {
    _todayCardOrder = List<String>.from(order);
    _hiddenTodayCards = Set<String>.from(hidden);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_kTodayCardOrderKey, _todayCardOrder);
    await prefs.setStringList(_kHiddenTodayCardsKey, _hiddenTodayCards.toList());
    notifyListeners();
  }

  Future<void> resetTodayLayout() => setTodayLayout(
        order: defaultTodayCardOrder,
        hidden: const {},
      );

  // ---- Vet Contacts Directory (v0.4.4-beta) ----
  Future<VetContact> saveVetContact(VetContact contact) async {
    final toSave = contact.id.isEmpty ? contact.copyWith(id: _uuid.v4()) : contact;
    await _db.upsertVetContact(toSave);
    _vetContacts = await _db.getVetContacts();
    notifyListeners();
    return toSave;
  }

  Future<void> deleteVetContact(String id) async {
    await _db.deleteVetContact(id);
    _vetContacts = await _db.getVetContacts();
    notifyListeners();
  }

  // ---- Recurring Care Tasks & Milestones (v0.4.5-beta) ----
  List<CareTask> careTasksForPet(String petId) =>
      _careTasks.where((t) => t.petId == petId).toList();

  List<CareTask> get dueOrOverdueCareTasks =>
      _careTasks.where((t) => t.isOverdue || t.isDueSoon).toList();

  Future<CareTask> saveCareTask(CareTask task) async {
    final toSave = task.id.isEmpty ? task.copyWith(id: _uuid.v4()) : task;
    await _db.upsertCareTask(toSave);
    _careTasks = await _db.getCareTasks();
    notifyListeners();
    return toSave;
  }

  Future<void> markCareTaskDone(CareTask task) async {
    final now = DateTime.now();
    final updated = task.isMilestone
        ? task.copyWith(lastDoneAt: now)
        : task.copyWith(
            lastDoneAt: now,
            nextDueAt: now.add(Duration(days: task.intervalDays)),
          );
    await saveCareTask(updated);
  }

  Future<void> deleteCareTask(String id) async {
    await _db.deleteCareTask(id);
    _careTasks = await _db.getCareTasks();
    notifyListeners();
  }

  // ---- One-Tap Routine Bundles (v0.4.3-beta) ----
  List<RoutineBundle> routineBundlesForPet(String petId) =>
      _routineBundles.where((r) => r.petId == petId).toList();

  Future<RoutineBundle> saveRoutineBundle(RoutineBundle bundle) async {
    final toSave = bundle.id.isEmpty ? bundle.copyWith(id: _uuid.v4()) : bundle;
    await _db.upsertRoutineBundle(toSave);
    _routineBundles = await _db.getRoutineBundles();
    notifyListeners();
    return toSave;
  }

  Future<void> deleteRoutineBundle(String id) async {
    await _db.deleteRoutineBundle(id);
    _routineBundles = await _db.getRoutineBundles();
    notifyListeners();
  }

  /// Executes a RoutineBundle in one tap: marks bundled due doses given, logs
  /// meal, water refill, and optional care entry, returning a count of actions logged.
  Future<int> runRoutineBundle(RoutineBundle bundle) async {
    final doseLogs = <DoseLog>[];
    final updatedMeds = <Medication>[];
    FeedingLog? feedingLog;
    WaterLog? waterLog;
    CareLog? careLog;

    final now = DateTime.now();
    final schedule = todaySchedule;
    for (final medId in bundle.medicationIds) {
      for (final item in schedule) {
        if (item.medication.id == medId &&
            item.pet.id == bundle.petId &&
            !item.isHandled) {
          doseLogs.add(DoseLog(
            id: _uuid.v4(),
            medicationId: item.medication.id,
            petId: item.pet.id,
            dateKey: todayKey,
            scheduledSlot: item.scheduledSlot,
            givenAt: now,
            note: 'Routine: ${bundle.name}',
          ));
          if (item.medication.remainingDoses != null &&
              item.medication.remainingDoses! > 0) {
            updatedMeds.add(
              item.medication.copyWith(
                remainingDoses: (item.medication.remainingDoses! - 1).clamp(0.0, 99999.0),
              ),
            );
          }
          break;
        }
      }
    }
    if (bundle.includeMeal) {
      final mealType = bundle.timeOfDay == 'morning'
          ? MealType.breakfast
          : (bundle.timeOfDay == 'evening' ? MealType.dinner : MealType.other);
      feedingLog = FeedingLog(
        id: _uuid.v4(),
        petId: bundle.petId,
        mealType: mealType,
        foodName: bundle.defaultFoodName.isNotEmpty
            ? bundle.defaultFoodName
            : '${bundle.name} Meal',
        amount: bundle.defaultFoodAmount,
        unit: bundle.defaultFoodUnit,
        fedAt: now,
        notes: 'Routine: ${bundle.name}',
      );
    }
    if (bundle.includeWater) {
      waterLog = WaterLog(
        id: _uuid.v4(),
        petId: bundle.petId,
        action: 'Refilled',
        loggedAt: now,
        notes: 'Routine: ${bundle.name}',
      );
    }
    if (bundle.includeCare && bundle.careSummary.trim().isNotEmpty) {
      careLog = CareLog(
        id: _uuid.v4(),
        petId: bundle.petId,
        category: CareCategory.other,
        summary: bundle.careSummary.trim(),
        loggedAt: now,
        notes: 'Routine: ${bundle.name}',
      );
    }
    final logged = doseLogs.length +
        (feedingLog != null ? 1 : 0) +
        (waterLog != null ? 1 : 0) +
        (careLog != null ? 1 : 0);
    if (logged == 0) return 0;

    await _db.runRoutineAtomic(
      doseLogs: doseLogs,
      updatedMedications: updatedMeds,
      feedingLog: feedingLog,
      waterLog: waterLog,
      careLog: careLog,
    );
    final res = await Future.wait<dynamic>([
      if (doseLogs.isNotEmpty) _db.getDoseLogs(limit: 1000) else Future.value(null),
      if (updatedMeds.isNotEmpty) _db.getMedications() else Future.value(null),
      if (feedingLog != null) _db.getFeedingLogs() else Future.value(null),
      if (waterLog != null) _db.getWaterLogs() else Future.value(null),
      if (careLog != null) _db.getCareLogs() else Future.value(null),
    ]);
    if (res[0] != null) _doseLogs = res[0] as List<DoseLog>;
    if (res[1] != null) _medications = res[1] as List<Medication>;
    if (res[2] != null) _feedingLogs = res[2] as List<FeedingLog>;
    if (res[3] != null) _waterLogs = res[3] as List<WaterLog>;
    if (res[4] != null) _careLogs = res[4] as List<CareLog>;
    _rebuildLookupMaps();
    _invalidateCaches();
    notifyListeners();
    await _syncNotificationsSafe();
    await _syncWidgetSafe();
    return logged;
  }

  // ---- Weekly Care Digest (v0.5.0-beta) ----
  WeeklyDigest buildWeeklyDigest({String? petId}) {
    final cutoff = DateTime.now().subtract(const Duration(days: 7));
    bool match(String id) => petId == null || id == petId;
    final recentDoses =
        _doseLogs.where((d) => match(d.petId) && d.givenAt.isAfter(cutoff));
    return WeeklyDigest(
      dosesGiven: recentDoses.where((d) => !d.skipped).length,
      dosesSkipped: recentDoses.where((d) => d.skipped).length,
      mealsLogged:
          _feedingLogs.where((f) => match(f.petId) && f.fedAt.isAfter(cutoff)).length,
      waterRefills:
          _waterLogs.where((w) => match(w.petId) && w.loggedAt.isAfter(cutoff)).length,
      careEntries:
          _careLogs.where((c) => match(c.petId) && c.loggedAt.isAfter(cutoff)).length,
      upcomingVisitsCount: upcomingVisits.where((v) => match(v.petId)).length,
      dueTasksCount: dueOrOverdueCareTasks.where((t) => match(t.petId)).length,
    );
  }

  // ---- Density & What's New (v0.5.5-beta / v0.6.0-beta) ----
  Future<void> setCompactDensity(bool compact) async {
    if (_compactDensity == compact) return;
    _compactDensity = compact;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kCompactDensityKey, compact);
    notifyListeners();
  }

  Future<void> markWhatsNewSeen() async {
    _lastSeenVersion = AppConstants.appVersion;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLastSeenVersionKey, _lastSeenVersion);
    notifyListeners();
  }

  /// Pure helper computing consecutive days with at least one logged care/dose/meal
  /// activity ending today (or yesterday if today hasn't started yet).
  static int computeStreakDays({
    required Set<String> activeDateKeys,
    DateTime? nowOverride,
  }) {
    if (activeDateKeys.isEmpty) return 0;
    final now = nowOverride ?? DateTime.now();
    var cursor = DateTime(now.year, now.month, now.day);
    if (!activeDateKeys.contains(DoseLog.formatDateKey(cursor))) {
      cursor = cursor.subtract(const Duration(days: 1));
    }
    int streak = 0;
    while (activeDateKeys.contains(DoseLog.formatDateKey(cursor))) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
      if (streak > 3650) break;
    }
    return streak;
  }

  int streakDaysForPet(String? petId) {
    bool match(String id) => petId == null || id == petId;
    final keys = <String>{};
    for (final d in _doseLogs) {
      if (match(d.petId)) keys.add(d.dateKey);
    }
    for (final f in _feedingLogs) {
      if (match(f.petId)) keys.add(DoseLog.formatDateKey(f.fedAt));
    }
    for (final w in _waterLogs) {
      if (match(w.petId)) keys.add(DoseLog.formatDateKey(w.loggedAt));
    }
    return computeStreakDays(activeDateKeys: keys);
  }

  // ---- Backup & Restore (v0.5.0-beta formatVersion 5) ----
  BackupBundle buildBackupBundle() => BackupBundle(
        formatVersion: 5,
        appVersion: AppConstants.appVersion,
        exportedAt: DateTime.now(),
        ownerName: _ownerName,
        usePounds: _usePounds,
        pets: _pets,
        medications: _medications,
        doseLogs: _doseLogs,
        vetVisits: _vetVisits,
        vaccinations: _vaccinations,
        weightLogs: _weightLogs,
        symptomLogs: _symptomLogs,
        visitPrepItems: _visitPrepItems,
        expenses: _expenses,
        feedingLogs: _feedingLogs,
        waterLogs: _waterLogs,
        foodSupplies: _foodSupplies,
        feedingGoals: _feedingGoals,
        careLogs: _careLogs,
        documents: _documents,
        vetContacts: _vetContacts,
        careTasks: _careTasks,
        routineBundles: _routineBundles,
      );

  Future<void> restoreFromBackup(
    BackupBundle bundle, {
    bool replaceExisting = true,
  }) async {
    await _db.restoreRecordsAtomic(
      replaceExisting: replaceExisting,
      pets: bundle.pets,
      medications: bundle.medications,
      doseLogs: bundle.doseLogs,
      vetVisits: bundle.vetVisits,
      vaccinations: bundle.vaccinations,
      weightLogs: bundle.weightLogs,
      symptomLogs: bundle.symptomLogs,
      visitPrepItems: bundle.visitPrepItems,
      expenses: bundle.expenses,
      foodSupplies: bundle.foodSupplies,
      feedingGoals: bundle.feedingGoals,
      feedingLogs: bundle.feedingLogs,
      waterLogs: bundle.waterLogs,
      careLogs: bundle.careLogs,
      documents: bundle.documents,
      vetContacts: bundle.vetContacts,
      careTasks: bundle.careTasks,
      routineBundles: bundle.routineBundles,
    );
    if (replaceExisting) {
      PetAvatar.clearCache();
    }
    if (bundle.ownerName.isNotEmpty) {
      await setOwnerProfile(name: bundle.ownerName, usePounds: bundle.usePounds);
    }
    await reloadAll();
    await _syncNotificationsSafe(force: true);
  }

  /// Returns SQLite database file size in bytes for Storage Health reporting.
  Future<int> getDatabaseSizeBytes() => _db.getDatabaseFileSizeBytes();

  /// Runs SQLite VACUUM to reclaim free pages and returns bytes freed (clamped >= 0).
  Future<int> optimizeDatabase() async {
    final before = await _db.getDatabaseFileSizeBytes();
    await _db.vacuumDatabase();
    final after = await _db.getDatabaseFileSizeBytes();
    return before > after ? (before - after) : 0;
  }

  /// Populates in-memory collections for widget and unit tests without touching SQLite.
  @visibleForTesting
  void seedForTest({
    String ownerName = '',
    double monthlyBudget = 0,
    List<Pet> pets = const [],
    List<Medication> medications = const [],
    List<DoseLog> doseLogs = const [],
    List<VetVisit> vetVisits = const [],
    List<Vaccination> vaccinations = const [],
    List<WeightLog> weightLogs = const [],
    List<SymptomLog> symptomLogs = const [],
    List<VisitPrepItem> visitPrepItems = const [],
    List<ExpenseEntry> expenses = const [],
    List<FeedingLog> feedingLogs = const [],
    List<WaterLog> waterLogs = const [],
    List<FoodSupply> foodSupplies = const [],
    List<FeedingGoal> feedingGoals = const [],
    List<CareLog> careLogs = const [],
    List<PetDocument> documents = const [],
    List<VetContact> vetContacts = const [],
    List<CareTask> careTasks = const [],
    List<RoutineBundle> routineBundles = const [],
  }) {
    _ownerName = ownerName;
    _monthlyBudget = monthlyBudget;
    _pets = List<Pet>.from(pets);
    _medications = List<Medication>.from(medications);
    _doseLogs = List<DoseLog>.from(doseLogs);
    _vetVisits = List<VetVisit>.from(vetVisits);
    _vaccinations = List<Vaccination>.from(vaccinations);
    _weightLogs = List<WeightLog>.from(weightLogs);
    _symptomLogs = List<SymptomLog>.from(symptomLogs);
    _visitPrepItems = List<VisitPrepItem>.from(visitPrepItems);
    _expenses = List<ExpenseEntry>.from(expenses);
    _feedingLogs = List<FeedingLog>.from(feedingLogs);
    _waterLogs = List<WaterLog>.from(waterLogs);
    _foodSupplies = List<FoodSupply>.from(foodSupplies);
    _feedingGoals = List<FeedingGoal>.from(feedingGoals);
    _careLogs = List<CareLog>.from(careLogs);
    _documents = List<PetDocument>.from(documents);
    _vetContacts = List<VetContact>.from(vetContacts);
    _careTasks = List<CareTask>.from(careTasks);
    _routineBundles = List<RoutineBundle>.from(routineBundles);
    _rebuildLookupMaps();
    _invalidateCaches();
    notifyListeners();
  }
}
