import 'package:flutter_test/flutter_test.dart';
import 'package:vet_pocket/models/care_log.dart';
import 'package:vet_pocket/models/dose_log.dart';
import 'package:vet_pocket/models/expense_entry.dart';
import 'package:vet_pocket/models/feeding_goal.dart';
import 'package:vet_pocket/models/feeding_log.dart';
import 'package:vet_pocket/models/food_supply.dart';
import 'package:vet_pocket/models/medication.dart';
import 'package:vet_pocket/models/pet.dart';
import 'package:vet_pocket/models/symptom_log.dart';
import 'package:vet_pocket/models/vaccination.dart';
import 'package:vet_pocket/models/vet_visit.dart';
import 'package:vet_pocket/models/visit_prep_item.dart';
import 'package:vet_pocket/models/water_log.dart';
import 'package:vet_pocket/models/weight_log.dart';
import 'package:vet_pocket/services/backup_service.dart';
import 'package:vet_pocket/services/handoff_service.dart';
import 'package:vet_pocket/services/notification_service.dart';
import 'package:vet_pocket/services/update_service.dart';
import 'package:vet_pocket/state/app_state.dart';

void main() {
  group('Pet model', () {
    test('round-trips map serialization including safety flags', () {
      final now = DateTime(2026, 12, 29);
      final pet = Pet(
        id: 'pet-1',
        name: 'Milo',
        species: PetSpecies.dog,
        breed: 'Golden Retriever',
        birthDate: DateTime(2022, 3, 14),
        weightKg: 29.4,
        microchipId: '985141002394812',
        allergies: const ['Penicillin', 'Chicken meal'],
        doNotGive: const ['Ibuprofen'],
        vetClinicName: 'Green Meadow Vet',
        vetPhone: '555-0100',
        emergencyVetName: 'Harbor ER',
        emergencyVetPhone: '555-0911',
        notes: 'Friendly boy',
        colorValue: 0xFF2A7B76,
        createdAt: now,
      );

      final restored = Pet.fromMap(pet.toMap());
      expect(restored.id, pet.id);
      expect(restored.name, 'Milo');
      expect(restored.species, PetSpecies.dog);
      expect(restored.allergies, ['Penicillin', 'Chicken meal']);
      expect(restored.doNotGive, ['Ibuprofen']);
      expect(restored.hasSafetyFlags, isTrue);
      expect(restored.microchipId, '985141002394812');
    });
  });

  group('Medication & Dosage Alert (v0.1.2)', () {
    test('computes low refill and estimated days left accurately', () {
      final med = Medication(
        id: 'med-1',
        petId: 'pet-1',
        name: 'Apoquel',
        dosage: '16 mg',
        frequency: 'Twice daily',
        scheduleTimes: const ['08:00', '20:00'],
        startDate: DateTime.now().subtract(const Duration(days: 5)),
        remainingDoses: 8,
        refillThreshold: 10,
        prescribedWeightKg: 20.0,
        createdAt: DateTime.now(),
      );

      expect(med.isLowRefill, isTrue);
      expect(med.estimatedDaysLeft, 4);
      expect(med.isDueToday, isTrue);

      final alerts = AppState.computeDosageAlerts(
        currentWeightKg: 22.5, // +12.5%
        medications: [med],
      );
      expect(alerts, hasLength(1));
      expect(alerts.first.percentChange, closeTo(12.5, 0.1));

      final noAlerts = AppState.computeDosageAlerts(
        currentWeightKg: 21.0, // +5%
        medications: [med],
      );
      expect(noAlerts, isEmpty);
    });
  });

  group('Notifications quiet hours (v0.1.1)', () {
    test('handles overnight quiet hours and shifts schedule time', () {
      expect(
        NotificationService.isInQuietHours(
          hour: 23,
          quietStartHour: 22,
          quietEndHour: 7,
        ),
        isTrue,
      );
      expect(
        NotificationService.isInQuietHours(
          hour: 5,
          quietStartHour: 22,
          quietEndHour: 7,
        ),
        isTrue,
      );
      expect(
        NotificationService.isInQuietHours(
          hour: 10,
          quietStartHour: 22,
          quietEndHour: 7,
        ),
        isFalse,
      );
      final shifted = NotificationService.adjustForQuietHours(
        hour: 6,
        minute: 30,
        quietStartHour: 22,
        quietEndHour: 7,
      );
      expect(shifted, (7, 0));
    });
  });

  group('Vaccinations, Weight, Symptoms, Prep & Expenses (v0.1.2-v0.1.4)', () {
    test('identifies overdue and due-soon vaccinations', () {
      final overdue = Vaccination(
        id: 'vac-1',
        petId: 'p1',
        name: 'Rabies',
        dateGiven: DateTime.now().subtract(const Duration(days: 400)),
        nextDueDate: DateTime.now().subtract(const Duration(days: 5)),
        createdAt: DateTime.now(),
      );
      expect(overdue.isOverdue, isTrue);
      expect(overdue.dueStatusLabel, 'Overdue');
      expect(Vaccination.fromMap(overdue.toMap()).name, 'Rabies');
    });

    test('round-trips SymptomLog, WeightLog, VisitPrepItem, and ExpenseEntry', () {
      final w = WeightLog(
        id: 'w1',
        petId: 'p1',
        weightKg: 10.2,
        recordedAt: DateTime(2026, 12, 1),
        note: 'Vet scale',
      );
      expect(WeightLog.fromMap(w.toMap()).weightKg, 10.2);

      final s = SymptomLog(
        id: 's1',
        petId: 'p1',
        tags: const ['Coughing', 'Lethargy'],
        severity: 4,
        notes: 'Started last night',
        photoPath: '/tmp/test.jpg',
        recordedAt: DateTime(2026, 12, 2),
      );
      final sBack = SymptomLog.fromMap(s.toMap());
      expect(sBack.tags, ['Coughing', 'Lethargy']);
      expect(sBack.severity, 4);
      expect(sBack.photoPath, '/tmp/test.jpg');

      final prep = VisitPrepItem(
        id: 'pr1',
        visitId: 'v1',
        text: 'Ask about cough',
        sourceType: 'symptom',
        isChecked: true,
        vetAnswer: 'Monitor 7 days',
        createdAt: DateTime(2026, 12, 3),
      );
      final prepBack = VisitPrepItem.fromMap(prep.toMap());
      expect(prepBack.isChecked, isTrue);
      expect(prepBack.vetAnswer, 'Monitor 7 days');

      final exp = ExpenseEntry(
        id: 'e1',
        petId: 'p1',
        category: ExpenseCategory.medicine,
        title: 'Apoquel refill',
        amount: 68.5,
        date: DateTime(2026, 12, 4),
      );
      expect(ExpenseEntry.fromMap(exp.toMap()).amount, 68.5);
    });
  });

  group('Handoff & JSON Backup/Restore (v0.1.5)', () {
    test('generates readable Pet Sitter Handoff summary', () {
      final pet = Pet(
        id: 'p1',
        name: 'Luna',
        species: PetSpecies.cat,
        allergies: const ['Penicillin'],
        vetPhone: '555-0199',
        colorValue: 0xFF2A7B76,
        createdAt: DateTime.now(),
      );
      final med = Medication(
        id: 'm1',
        petId: 'p1',
        name: 'Methimazole',
        dosage: '2.5 mg',
        frequency: 'Twice daily',
        scheduleTimes: const ['08:00', '20:00'],
        startDate: DateTime.now(),
        createdAt: DateTime.now(),
      );
      final text = HandoffService.buildCareSummary(
        pet: pet,
        medications: [med],
        upcomingVisits: const [],
        ownerName: 'Alex',
        formattedWeight: '9.5 lb',
      );
      expect(text, contains('LUNA'));
      expect(text, contains('Methimazole'));
      expect(text, contains('Twice daily @ 08:00, 20:00'));
      expect(text, contains('Penicillin'));
    });

    test('encodes and decodes full BackupBundle cleanly', () {
      final bundle = BackupBundle(
        appVersion: '0.2.0',
        exportedAt: DateTime(2026, 12, 29),
        ownerName: 'Alex',
        usePounds: true,
        pets: [
          Pet(
            id: 'p1',
            name: 'Luna',
            species: PetSpecies.cat,
            colorValue: 0xFF2A7B76,
            createdAt: DateTime(2026, 12, 1),
          ),
        ],
        medications: const [],
        doseLogs: const [],
        vetVisits: const [],
        vaccinations: const [],
        weightLogs: const [],
        symptomLogs: const [],
        visitPrepItems: const [],
        expenses: const [],
      );
      final raw = BackupService.encodeBackup(bundle);
      final restored = BackupService.decodeBackup(raw);
      expect(restored.ownerName, 'Alex');
      expect(restored.pets.single.name, 'Luna');
      expect(restored.totalRecords, 1);
    });
  });

  group('DoseLog, VetVisit, Safety & Updater', () {
    test('formats date keys, visits, safety flags, weights, and versions', () {
      expect(DoseLog.formatDateKey(DateTime(2026, 3, 5)), '2026-03-05');

      final futureVisit = VetVisit(
        id: 'v-1',
        petId: 'pet-1',
        clinicName: 'Green Meadow',
        reason: 'Annual exam',
        dateTime: DateTime.now().add(const Duration(days: 3)),
        cost: 95.5,
        status: VetVisitStatus.upcoming,
        createdAt: DateTime.now(),
      );
      expect(futureVisit.isUpcoming, isTrue);

      final state = AppState();
      final kg = state.weightInputToKg('22.0462');
      expect(kg, closeTo(10.0, 0.001));
      expect(state.formatWeight(10.0), '22.0 lb');

      final pet = Pet(
        id: 'p-1',
        name: 'Cleo',
        species: PetSpecies.cat,
        allergies: const ['Penicillin'],
        doNotGive: const ['Permethrin'],
        colorValue: 0xFF2A7B76,
        createdAt: DateTime.now(),
      );
      expect(
        state.safetyMatchesForMedication(pet, 'Amoxicillin / Penicillin'),
        contains('Allergy: Penicillin'),
      );

      final beta2 = AppVersion.tryParse('v0.1.0-beta.2')!;
      final v015 = AppVersion.tryParse('v0.1.5')!;
      final v020 = AppVersion.tryParse('v0.2.0')!;
      final v021 = AppVersion.tryParse('v0.2.1')!;
      expect(v015.isNewerThan(beta2), isTrue);
      expect(v020.isNewerThan(v015), isTrue);
      expect(v021.isNewerThan(v020), isTrue);
    });
  });

  group('Food, Water & Pantry Supplies (v0.2.1)', () {
    test('round-trips FeedingLog, formats amountLabel, and checks FoodSupply stock', () {
      final feeding = FeedingLog(
        id: 'f1',
        petId: 'p1',
        mealType: MealType.breakfast,
        foodName: 'Salmon Kibble',
        amount: 1.5,
        unit: 'cups',
        appetite: AppetiteStatus.ateSome,
        supplyId: 'sup-1',
        fedAt: DateTime(2026, 12, 29, 8, 15),
        notes: 'Added warm water',
      );
      expect(feeding.amountLabel, '1.5 cups');
      final fBack = FeedingLog.fromMap(feeding.toMap());
      expect(fBack.mealType, MealType.breakfast);
      expect(fBack.appetite, AppetiteStatus.ateSome);
      expect(fBack.supplyId, 'sup-1');

      final wholeMeal = feeding.copyWith(amount: 2.0, unit: 'cans');
      expect(wholeMeal.amountLabel, '2 cans');

      final water = WaterLog(
        id: 'w1',
        petId: 'p1',
        action: 'Fresh bowl & washed',
        amountOz: 16.0,
        bowlCleaned: true,
        loggedAt: DateTime(2026, 12, 29, 9, 0),
      );
      final wBack = WaterLog.fromMap(water.toMap());
      expect(wBack.bowlCleaned, isTrue);
      expect(wBack.amountLabel, '16 oz');

      final supply = FoodSupply(
        id: 'sup-1',
        petId: 'p1',
        name: 'Salmon Kibble Bag',
        remainingAmount: 3.5,
        totalAmount: 28,
        unit: 'cups',
        lowThreshold: 4.0,
        createdAt: DateTime(2026, 12, 1),
      );
      expect(supply.isLow, isTrue);
      expect(supply.stockRatio, closeTo(0.125, 0.001));
      expect(supply.remainingLabel, '3.5 / 28 cups');
      expect(FoodSupply.fromMap(supply.toMap()).name, 'Salmon Kibble Bag');
    });

    test('includes feeding summary in Pet Sitter Handoff and v2 backups', () {
      final pet = Pet(
        id: 'p1',
        name: 'Max',
        species: PetSpecies.dog,
        colorValue: 0xFF2A7B76,
        createdAt: DateTime(2026, 12, 1),
      );
      final text = HandoffService.buildCareSummary(
        pet: pet,
        medications: const [],
        upcomingVisits: const [],
        ownerName: 'Sam',
        formattedWeight: '30.0 lb',
        feedingSummary: 'Salmon Kibble — 1.5 cups (Breakfast)',
      );
      expect(text, contains('FEEDING'));
      expect(text, contains('Salmon Kibble — 1.5 cups'));

      final v2Bundle = BackupBundle(
        formatVersion: 2,
        appVersion: '0.2.1',
        exportedAt: DateTime(2026, 12, 29),
        ownerName: 'Sam',
        usePounds: true,
        pets: [pet],
        medications: const [],
        doseLogs: const [],
        vetVisits: const [],
        vaccinations: const [],
        weightLogs: const [],
        symptomLogs: const [],
        visitPrepItems: const [],
        expenses: const [],
        feedingLogs: [
          FeedingLog(
            id: 'f1',
            petId: 'p1',
            mealType: MealType.dinner,
            foodName: 'Kibble',
            amount: 1.0,
            unit: 'cups',
            fedAt: DateTime(2026, 12, 29, 18, 0),
          ),
        ],
        waterLogs: [
          WaterLog(
            id: 'wt1',
            petId: 'p1',
            loggedAt: DateTime(2026, 12, 29, 18, 5),
          ),
        ],
        foodSupplies: [
          FoodSupply(
            id: 's1',
            name: 'Kibble Bag',
            remainingAmount: 10,
            totalAmount: 20,
            unit: 'cups',
            createdAt: DateTime(2026, 12, 1),
          ),
        ],
      );
      final decoded = BackupService.decodeBackup(BackupService.encodeBackup(v2Bundle));
      expect(decoded.formatVersion, 2);
      expect(decoded.feedingLogs, hasLength(1));
      expect(decoded.waterLogs, hasLength(1));
      expect(decoded.foodSupplies, hasLength(1));

      // Backward compatibility check: v1 backup without food/water keys decodes cleanly
      final v1Legacy = BackupService.decodeBackup(
        '{"app":"VetPocket","format_version":1,"app_version":"0.2.0","pets":[]}',
      );
      expect(v1Legacy.feedingLogs, isEmpty);
      expect(v1Legacy.waterLogs, isEmpty);
      expect(v1Legacy.foodSupplies, isEmpty);
      expect(v1Legacy.feedingGoals, isEmpty);
      expect(v1Legacy.careLogs, isEmpty);
    });
  });

  group('Goals, Nutrition Alerts, Cost-per-Day & Care Logs (v0.2.2–v0.3.0)', () {
    test('round-trips FeedingGoal and CareLog and computes cost-per-day', () {
      final goal = FeedingGoal(
        petId: 'p1',
        dailyFoodAmount: 2.0,
        dailyFoodUnit: 'cups',
        dailyWaterRefills: 2,
        mealReminderTimes: const ['08:00', '18:00'],
      );
      final gBack = FeedingGoal.fromMap(goal.toMap());
      expect(gBack.hasFoodGoal, isTrue);
      expect(gBack.mealReminderTimes, ['08:00', '18:00']);

      final care = CareLog(
        id: 'c1',
        petId: 'p1',
        category: CareCategory.litterBox,
        summary: 'Full litter swap',
        loggedAt: DateTime(2026, 12, 29, 10, 0),
      );
      final cBack = CareLog.fromMap(care.toMap());
      expect(cBack.category, CareCategory.litterBox);
      expect(cBack.summary, 'Full litter swap');

      final supply = FoodSupply(
        id: 'sup-cost',
        petId: 'p1',
        name: 'Kibble 28-cup bag',
        remainingAmount: 14,
        totalAmount: 28,
        unit: 'cups',
        bagCost: 56.0,
        createdAt: DateTime(2026, 12, 1),
      );
      expect(supply.estimatedDaysLeft(2.0), 7);
      expect(supply.costPerDay(2.0), closeTo(4.0, 0.001));
    });

    test('triggers refused meal, feeding drop, and missed water alerts accurately', () {
      final pet = Pet(
        id: 'p1',
        name: 'Luna',
        species: PetSpecies.cat,
        colorValue: 0xFF2A7B76,
        createdAt: DateTime(2026, 11, 1),
      );
      final now = DateTime(2026, 12, 29, 19, 0);
      final feedings = <FeedingLog>[
        // Refused meal 2 hours ago
        FeedingLog(
          id: 'f-refused',
          petId: 'p1',
          mealType: MealType.dinner,
          foodName: 'Wet Pate',
          amount: 1,
          unit: 'cans',
          appetite: AppetiteStatus.refused,
          fedAt: now.subtract(const Duration(hours: 2)),
        ),
        // Prior 3 days averaging 2 meals/day -> today has 1 meal (50% <= 70%)
        for (int d = 1; d <= 3; d++) ...[
          FeedingLog(
            id: 'f-$d-am',
            petId: 'p1',
            mealType: MealType.breakfast,
            foodName: 'Wet Pate',
            amount: 1,
            unit: 'cans',
            fedAt: DateTime(2026, 12, 29 - d, 8, 0),
          ),
          FeedingLog(
            id: 'f-$d-pm',
            petId: 'p1',
            mealType: MealType.dinner,
            foodName: 'Wet Pate',
            amount: 1,
            unit: 'cans',
            fedAt: DateTime(2026, 12, 29 - d, 18, 0),
          ),
        ],
      ];
      final waters = <WaterLog>[
        for (int d = 1; d <= 3; d++)
          WaterLog(
            id: 'w-$d',
            petId: 'p1',
            loggedAt: DateTime(2026, 12, 29 - d, 9, 0),
          ),
      ];

      final alerts = AppState.computeNutritionAlerts(
        pet: pet,
        feedings: feedings,
        waters: waters,
        nowOverride: now,
      );
      expect(alerts.length, 3);
      expect(alerts.any((a) => a.title.contains('refused')), isTrue);
      expect(alerts.any((a) => a.title.contains('Lower feeding')), isTrue);
      expect(alerts.any((a) => a.title.contains('No water refill')), isTrue);
    });

    test('round-trips formatVersion 3 BackupBundle with goals and care logs', () {
      final v3 = BackupBundle(
        formatVersion: 3,
        appVersion: '0.3.0',
        exportedAt: DateTime(2026, 12, 29),
        ownerName: 'Alex',
        usePounds: true,
        pets: const [],
        medications: const [],
        doseLogs: const [],
        vetVisits: const [],
        vaccinations: const [],
        weightLogs: const [],
        symptomLogs: const [],
        visitPrepItems: const [],
        expenses: const [],
        feedingGoals: const [
          FeedingGoal(
            petId: 'p1',
            dailyFoodAmount: 2,
            dailyFoodUnit: 'cups',
            dailyWaterRefills: 2,
            mealReminderTimes: ['08:00'],
          ),
        ],
        careLogs: [
          CareLog(
            id: 'c1',
            petId: 'p1',
            category: CareCategory.misting,
            summary: 'Morning mist',
            loggedAt: DateTime(2026, 12, 29, 8, 0),
          ),
        ],
      );
      final back = BackupService.decodeBackup(BackupService.encodeBackup(v3));
      expect(back.formatVersion, 3);
      expect(back.feedingGoals, hasLength(1));
      expect(back.careLogs, hasLength(1));
      expect(AppVersion.tryParse('v0.3.0')!.isNewerThan(AppVersion.tryParse('v0.2.1')!), isTrue);
    });
  });
}
