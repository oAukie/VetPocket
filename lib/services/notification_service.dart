import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../models/feeding_goal.dart';
import '../models/medication.dart';
import '../models/pet.dart';
import '../models/vet_visit.dart';

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  static const String doseChannelId = 'vetpocket_doses';
  static const String visitChannelId = 'vetpocket_visits';
  static const String refillChannelId = 'vetpocket_refills';
  static const String mealChannelId = 'vetpocket_meals';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized || kIsWeb) return;
    try {
      tz.initializeTimeZones();
      const android = AndroidInitializationSettings('@mipmap/ic_launcher');
      const settings = InitializationSettings(android: android);
      await _plugin.initialize(settings: settings);
      _initialized = true;
    } catch (e) {
      debugPrint('NotificationService init skipped: $e');
    }
  }

  Future<bool> requestPermission() async {
    await initialize();
    if (!_initialized) return false;
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final granted = await android?.requestNotificationsPermission();
      return granted ?? true;
    } catch (_) {
      return false;
    }
  }

  /// Pure helper checking if a given [hour]:[minute] falls inside quiet hours.
  /// Handles overnight ranges (e.g., 22 -> 7) as well as same-day ranges.
  static bool isInQuietHours({
    required int hour,
    required int quietStartHour,
    required int quietEndHour,
  }) {
    if (quietStartHour == quietEndHour) return false;
    if (quietStartHour > quietEndHour) {
      return hour >= quietStartHour || hour < quietEndHour;
    }
    return hour >= quietStartHour && hour < quietEndHour;
  }

  /// Shifts a scheduled hour outside quiet hours to [quietEndHour]:00 when needed.
  static (int hour, int minute) adjustForQuietHours({
    required int hour,
    required int minute,
    required int quietStartHour,
    required int quietEndHour,
  }) {
    if (isInQuietHours(
      hour: hour,
      quietStartHour: quietStartHour,
      quietEndHour: quietEndHour,
    )) {
      return (quietEndHour, 0);
    }
    return (hour, minute);
  }

  Future<void> showTestNotification() async {
    await initialize();
    if (!_initialized) return;
    await requestPermission();
    await _plugin.show(
      id: 999001,
      title: 'VetPocket Reminders Active',
      body: 'Dose, meal, vet visit, and low-refill alerts are ready on this device.',
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          doseChannelId,
          'Medicine Dose Reminders',
          channelDescription: 'Daily reminders to give scheduled pet medications',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
    );
  }

  Future<int> syncReminders({
    required bool enabled,
    required int quietStartHour,
    required int quietEndHour,
    required List<Pet> pets,
    required List<Medication> medications,
    required List<VetVisit> visits,
    List<FeedingGoal> feedingGoals = const [],
  }) async {
    await initialize();
    if (!_initialized) return 0;

    await _plugin.cancelAll();
    if (!enabled) return 0;

    final petNames = {for (final p in pets) p.id: p.name};
    final now = tz.TZDateTime.now(tz.local);
    int scheduledCount = 0;

    // 1. Daily dose reminders for active scheduled meds
    int medIdx = 0;
    for (final med in medications) {
      if (!med.isActive || med.frequency == 'As needed') continue;
      final petName = petNames[med.petId] ?? 'your pet';
      for (final slot in med.scheduleTimes) {
        final parts = slot.split(':');
        if (parts.length != 2) continue;
        final rawHour = int.tryParse(parts[0]);
        final rawMin = int.tryParse(parts[1]);
        if (rawHour == null || rawMin == null) continue;
        final (hour, minute) = adjustForQuietHours(
          hour: rawHour,
          minute: rawMin,
          quietStartHour: quietStartHour,
          quietEndHour: quietEndHour,
        );

        var nextFire = tz.TZDateTime(
          tz.local,
          now.year,
          now.month,
          now.day,
          hour,
          minute,
        );
        if (nextFire.isBefore(now)) {
          nextFire = nextFire.add(const Duration(days: 1));
        }

        final notifId = 1000 + medIdx;
        medIdx++;
        if (medIdx > 120) break;

        try {
          await _plugin.zonedSchedule(
            id: notifId,
            title: 'Time for $petName\'s ${med.name}',
            body: '${med.dosage} • Scheduled for $slot',
            scheduledDate: nextFire,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            matchDateTimeComponents: DateTimeComponents.time,
            notificationDetails: const NotificationDetails(
              android: AndroidNotificationDetails(
                doseChannelId,
                'Medicine Dose Reminders',
                channelDescription: 'Daily reminders for scheduled pet meds',
                importance: Importance.high,
                priority: Priority.high,
              ),
            ),
          );
          scheduledCount++;
        } catch (e) {
          debugPrint('Dose schedule failed: $e');
        }
      }
    }

    // 2. Daily meal reminders from FeedingGoals (v0.2.2)
    int mealIdx = 0;
    for (final goal in feedingGoals) {
      final petName = petNames[goal.petId] ?? 'your pet';
      for (final slot in goal.mealReminderTimes) {
        final parts = slot.split(':');
        if (parts.length != 2) continue;
        final rawHour = int.tryParse(parts[0]);
        final rawMin = int.tryParse(parts[1]);
        if (rawHour == null || rawMin == null) continue;
        final (hour, minute) = adjustForQuietHours(
          hour: rawHour,
          minute: rawMin,
          quietStartHour: quietStartHour,
          quietEndHour: quietEndHour,
        );
        var nextFire = tz.TZDateTime(
          tz.local,
          now.year,
          now.month,
          now.day,
          hour,
          minute,
        );
        if (nextFire.isBefore(now)) {
          nextFire = nextFire.add(const Duration(days: 1));
        }
        try {
          await _plugin.zonedSchedule(
            id: 4000 + mealIdx,
            title: 'Feeding & water check for $petName',
            body: goal.hasFoodGoal
                ? 'Daily goal: ${goal.dailyFoodAmount} ${goal.dailyFoodUnit}'
                : 'Time for a meal and fresh water check!',
            scheduledDate: nextFire,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            matchDateTimeComponents: DateTimeComponents.time,
            notificationDetails: const NotificationDetails(
              android: AndroidNotificationDetails(
                mealChannelId,
                'Feeding & Water Reminders',
                channelDescription: 'Daily reminders for pet meals and fresh water',
                importance: Importance.defaultImportance,
                priority: Priority.defaultPriority,
              ),
            ),
          );
          mealIdx++;
          scheduledCount++;
        } catch (e) {
          debugPrint('Meal schedule failed: $e');
        }
      }
    }

    // 3. Vet visit reminders (24h and 2h before)
    int visitIdx = 0;
    for (final visit in visits) {
      if (!visit.isUpcoming) continue;
      final petName = petNames[visit.petId] ?? 'your pet';
      final offsets = [
        (const Duration(hours: 24), 'tomorrow'),
        (const Duration(hours: 2), 'in 2 hours'),
      ];
      for (final (offset, label) in offsets) {
        final fireLocal = visit.dateTime.subtract(offset);
        if (fireLocal.isBefore(DateTime.now())) continue;
        var scheduled = tz.TZDateTime.from(fireLocal, tz.local);
        if (isInQuietHours(
          hour: scheduled.hour,
          quietStartHour: quietStartHour,
          quietEndHour: quietEndHour,
        )) {
          scheduled = tz.TZDateTime(
            tz.local,
            scheduled.year,
            scheduled.month,
            scheduled.day,
            quietEndHour,
            0,
          );
          if (scheduled.isBefore(now)) continue;
        }
        try {
          await _plugin.zonedSchedule(
            id: 2000 + visitIdx,
            title: 'Vet visit $label for $petName',
            body:
                '${visit.reason.isEmpty ? 'Appointment' : visit.reason}${visit.clinicName.isNotEmpty ? ' at ${visit.clinicName}' : ''}',
            scheduledDate: scheduled,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            notificationDetails: const NotificationDetails(
              android: AndroidNotificationDetails(
                visitChannelId,
                'Vet Visit Reminders',
                channelDescription: 'Reminders 24h and 2h before vet visits',
                importance: Importance.high,
                priority: Priority.high,
              ),
            ),
          );
          visitIdx++;
          scheduledCount++;
        } catch (e) {
          debugPrint('Visit schedule failed: $e');
        }
      }
    }

    // 4. Low-refill morning summary (at quietEndHour + 1, capped at 10:00)
    final lowMeds = medications.where((m) => m.isLowRefill).toList();
    if (lowMeds.isNotEmpty) {
      final names = lowMeds.take(3).map((m) => m.name).join(', ');
      final extra = lowMeds.length > 3 ? ' +${lowMeds.length - 3} more' : '';
      final morningHour = (quietEndHour + 1).clamp(8, 10);
      var refillFire = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day,
        morningHour,
        0,
      );
      if (refillFire.isBefore(now)) {
        refillFire = refillFire.add(const Duration(days: 1));
      }
      try {
        await _plugin.zonedSchedule(
          id: 3001,
          title: 'Low medicine refill alert',
          body: 'Running low on: $names$extra',
          scheduledDate: refillFire,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: DateTimeComponents.time,
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails(
              refillChannelId,
              'Low Refill Alerts',
              channelDescription: 'Daily alert when a pet medication runs low',
              importance: Importance.defaultImportance,
              priority: Priority.defaultPriority,
            ),
          ),
        );
        scheduledCount++;
      } catch (e) {
        debugPrint('Refill schedule failed: $e');
      }
    }

    return scheduledCount;
  }
}
