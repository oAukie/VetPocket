import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:vet_pocket/models/care_log.dart';
import 'package:vet_pocket/models/care_task.dart';
import 'package:vet_pocket/models/dose_log.dart';
import 'package:vet_pocket/models/expense_entry.dart';
import 'package:vet_pocket/models/feeding_goal.dart';
import 'package:vet_pocket/models/feeding_log.dart';
import 'package:vet_pocket/models/food_supply.dart';
import 'package:vet_pocket/models/medication.dart';
import 'package:vet_pocket/models/pet.dart';
import 'package:vet_pocket/models/pet_document.dart';
import 'package:vet_pocket/models/routine_bundle.dart';
import 'package:vet_pocket/models/symptom_log.dart';
import 'package:vet_pocket/models/vaccination.dart';
import 'package:vet_pocket/models/vet_contact.dart';
import 'package:vet_pocket/models/vet_visit.dart';
import 'package:vet_pocket/models/water_log.dart';
import 'package:vet_pocket/models/weight_log.dart';
import 'package:vet_pocket/screens/activity_timeline_screen.dart';
import 'package:vet_pocket/screens/care_tasks_screen.dart';
import 'package:vet_pocket/screens/document_vault_screen.dart';
import 'package:vet_pocket/screens/dose_calendar_screen.dart';
import 'package:vet_pocket/screens/expenses_screen.dart';
import 'package:vet_pocket/screens/food_water_screen.dart';
import 'package:vet_pocket/screens/global_search_screen.dart';
import 'package:vet_pocket/screens/meds_screen.dart';
import 'package:vet_pocket/screens/pet_detail_screen.dart';
import 'package:vet_pocket/screens/pets_screen.dart';
import 'package:vet_pocket/screens/routines_screen.dart';
import 'package:vet_pocket/screens/sitter_mode_screen.dart';
import 'package:vet_pocket/screens/today_screen.dart';
import 'package:vet_pocket/screens/vet_contacts_screen.dart';
import 'package:vet_pocket/screens/visits_screen.dart';
import 'package:vet_pocket/state/app_state.dart';
import 'package:vet_pocket/theme/app_theme.dart';
import 'package:vet_pocket/widgets/status_banner.dart';

AppState _buildPopulatedState() {
  final now = DateTime.now();
  final todayKey = DoseLog.formatDateKey(now);
  final state = AppState();
  state.seedForTest(
    ownerName: 'Alex',
    monthlyBudget: 100,
    pets: [
      Pet(
        id: 'p1',
        name: 'Biscuit',
        species: PetSpecies.dog,
        breed: 'Golden Retriever',
        birthDate: DateTime(now.year - 3, now.month, now.day),
        weightKg: 28.0,
        allergies: const ['Penicillin'],
        doNotGive: const ['Ibuprofen'],
        vetClinicName: 'Oak Creek Vet',
        vetPhone: '555-0100',
        colorValue: 0xFFD9822B,
        createdAt: now.subtract(const Duration(days: 200)),
      ),
      Pet(
        id: 'p2',
        name: 'Miso',
        species: PetSpecies.cat,
        breed: 'British Shorthair',
        birthDate: DateTime(now.year - 2, now.month, now.day),
        weightKg: 4.5,
        colorValue: 0xFF8C6BB1,
        createdAt: now.subtract(const Duration(days: 150)),
      ),
    ],
    medications: [
      Medication(
        id: 'm1',
        petId: 'p1',
        name: 'Carprofen',
        dosage: '50 mg',
        frequency: 'Twice daily',
        scheduleTimes: const ['08:00', '20:00'],
        startDate: now.subtract(const Duration(days: 10)),
        remainingDoses: 3,
        refillThreshold: 5,
        prescribedWeightKg: 22.0, // triggers >=10% dosage alert!
        instructions: 'Give with food',
        createdAt: now.subtract(const Duration(days: 10)),
      ),
      Medication(
        id: 'm2',
        petId: 'p2',
        name: 'Prednisolone',
        dosage: '2.5 mg',
        frequency: 'Every other day',
        scheduleTimes: const ['09:00'],
        startDate: now,
        intervalDays: 2,
        taperNote: 'Week 2: step down to 1.25 mg',
        remainingDoses: 12,
        createdAt: now.subtract(const Duration(days: 4)),
      ),
    ],
    doseLogs: [
      DoseLog(
        id: 'dl1',
        medicationId: 'm1',
        petId: 'p1',
        dateKey: todayKey,
        scheduledSlot: '08:00',
        givenAt: now.subtract(const Duration(hours: 2)),
        note: 'Took easily with peanut butter',
      ),
      DoseLog(
        id: 'dl2',
        medicationId: 'm2',
        petId: 'p2',
        dateKey: todayKey,
        scheduledSlot: '09:00',
        givenAt: now.subtract(const Duration(hours: 1)),
        skipped: true,
        skipReason: 'Vet advised holding morning dose',
      ),
    ],
    vetVisits: [
      VetVisit(
        id: 'v1',
        petId: 'p1',
        clinicName: 'Oak Creek Vet',
        vetName: 'Dr. Rivera',
        reason: 'Annual wellness check & blood panel',
        dateTime: now.add(const Duration(days: 5)),
        cost: 125.0,
        createdAt: now,
      ),
    ],
    vaccinations: [
      Vaccination(
        id: 'vac1',
        petId: 'p1',
        name: 'Rabies',
        dateGiven: now.subtract(const Duration(days: 400)),
        nextDueDate: now.subtract(const Duration(days: 15)),
        clinicName: 'Oak Creek Vet',
        createdAt: now,
      ),
    ],
    weightLogs: [
      WeightLog(
        id: 'w1',
        petId: 'p1',
        weightKg: 24.0,
        recordedAt: now.subtract(const Duration(days: 60)),
      ),
      WeightLog(
        id: 'w2',
        petId: 'p1',
        weightKg: 28.0,
        recordedAt: now.subtract(const Duration(days: 1)),
      ),
    ],
    symptomLogs: [
      SymptomLog(
        id: 's1',
        petId: 'p1',
        tags: const ['Limping or stiffness'],
        severity: 3,
        notes: 'Slight stiffness after long walk',
        recordedAt: now.subtract(const Duration(hours: 6)),
      ),
    ],
    expenses: [
      ExpenseEntry(
        id: 'e1',
        petId: 'p1',
        category: ExpenseCategory.medicine,
        title: 'Carprofen refill',
        amount: 45.0,
        date: now.subtract(const Duration(days: 2)),
      ),
    ],
    feedingLogs: [
      FeedingLog(
        id: 'f1',
        petId: 'p1',
        mealType: MealType.breakfast,
        foodName: 'Salmon Kibble',
        amount: 1.5,
        unit: 'cups',
        appetite: AppetiteStatus.refused, // triggers nutrition alert!
        fedAt: now.subtract(const Duration(hours: 3)),
      ),
    ],
    waterLogs: [
      WaterLog(
        id: 'wt1',
        petId: 'p1',
        action: 'Refilled',
        loggedAt: now.subtract(const Duration(hours: 2)),
      ),
    ],
    foodSupplies: [
      FoodSupply(
        id: 'fs1',
        petId: 'p1',
        name: 'Salmon Kibble Bag',
        totalAmount: 40,
        remainingAmount: 4,
        unit: 'cups',
        lowThreshold: 8,
        bagCost: 58.0,
        openedAt: now.subtract(const Duration(days: 18)),
        lastRefilledAt: now.subtract(const Duration(days: 18)),
        createdAt: now.subtract(const Duration(days: 18)),
      ),
    ],
    feedingGoals: [
      const FeedingGoal(
        petId: 'p1',
        dailyFoodAmount: 3.0,
        dailyFoodUnit: 'cups',
        dailyWaterRefills: 2,
        mealReminderTimes: ['07:30', '18:00'],
      ),
    ],
    careLogs: [
      CareLog(
        id: 'cl1',
        petId: 'p2',
        category: CareCategory.litterBox,
        summary: 'Scooped litter box',
        loggedAt: now.subtract(const Duration(hours: 4)),
      ),
    ],
    documents: [
      PetDocument(
        id: 'doc1',
        petId: 'p1',
        title: 'Rabies Certificate 2026',
        category: DocumentCategory.vaccineRecord,
        filePath: '/nonexistent/rabies.pdf',
        fileName: 'rabies.pdf',
        mimeType: 'application/pdf',
        fileSizeBytes: 120000,
        addedAt: now,
      ),
    ],
    vetContacts: [
      const VetContact(
        id: 'vc1',
        name: 'Oak Creek Animal Hospital',
        category: ContactCategory.primaryVet,
        phone: '555-0100',
        email: 'care@oakcreekvet.example',
        hours: 'Mon–Sat 8am–6pm',
      ),
    ],
    careTasks: [
      CareTask(
        id: 'ct1',
        petId: 'p1',
        title: 'Flea & tick preventive',
        category: CareTaskCategory.fleaTick,
        intervalDays: 30,
        nextDueAt: now.subtract(const Duration(days: 2)),
      ),
    ],
    routineBundles: [
      const RoutineBundle(
        id: 'rb1',
        petId: 'p1',
        name: 'Morning Care',
        timeOfDay: 'morning',
        medicationIds: ['m1'],
        includeMeal: true,
        defaultFoodName: 'Salmon Kibble',
        defaultFoodAmount: 1.5,
        defaultFoodUnit: 'cups',
        includeWater: true,
      ),
    ],
  );
  return state;
}

Widget _wrap(AppState state, Widget child, {bool dark = false}) {
  return ChangeNotifierProvider<AppState>.value(
    value: state,
    child: MaterialApp(
      theme: dark ? AppTheme.dark() : AppTheme.light(),
      home: child,
    ),
  );
}

void main() {
  test('O(1) lookup maps & memoized alert getters work with populated data', () {
    final state = _buildPopulatedState();
    expect(state.petById('p1')?.name, 'Biscuit');
    expect(state.petById('missing'), isNull);
    expect(state.medicationById('m2')?.name, 'Prednisolone');
    expect(state.foodSupplyById('fs1')?.isLow, isTrue);
    expect(state.feedingGoalForPet('p1').dailyFoodAmount, 3.0);
    expect(state.allDosageAlerts.length, 1);
    expect(identical(state.allDosageAlerts, state.allDosageAlerts), isTrue);
    expect(state.overdueVaccinations.length, 1);
    expect(identical(state.overdueVaccinations, state.overdueVaccinations), isTrue);
    expect(state.allNutritionAlerts.length, 1);
    expect(identical(state.allNutritionAlerts, state.allNutritionAlerts), isTrue);
    expect(state.streakDaysForPet('p1'), greaterThanOrEqualTo(1));
  });

  testWidgets('StatusBanner renders cleanly for all tones in dark mode', (tester) async {
    final state = _buildPopulatedState();
    await tester.pumpWidget(
      _wrap(
        state,
        const Scaffold(
          body: Column(
            children: [
              StatusBanner(tone: BannerTone.warning, icon: Icons.warning, title: 'Warn', bullets: ['A']),
              StatusBanner(tone: BannerTone.danger, icon: Icons.error, title: 'Danger', message: 'Bad'),
              StatusBanner(tone: BannerTone.info, icon: Icons.info, title: 'Info', message: 'Tip'),
              StatusBanner(tone: BannerTone.success, icon: Icons.check, title: 'OK'),
            ],
          ),
        ),
        dark: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  group('v0.8.0-beta Populated Multi-Pet Screen Tests (360x720)', () {
    final screens = <String, Widget Function()>{
      'TodayScreen': () => TodayScreen(onNavigateTab: (_) {}),
      'PetsScreen': () => const PetsScreen(),
      'PetDetailScreen': () => const PetDetailScreen(petId: 'p1'),
      'MedsScreen': () => const MedsScreen(),
      'VisitsScreen': () => const VisitsScreen(),
      'FoodWaterScreen': () => const FoodWaterScreen(),
      'ExpensesScreen': () => const ExpensesScreen(),
      'DoseCalendarScreen': () => const DoseCalendarScreen(),
      'RoutinesScreen': () => const RoutinesScreen(),
      'SitterModeScreen': () => const SitterModeScreen(),
      'VetContactsScreen': () => const VetContactsScreen(),
      'CareTasksScreen': () => const CareTasksScreen(),
      'DocumentVaultScreen': () => const DocumentVaultScreen(),
      'ActivityTimelineScreen': () => const ActivityTimelineScreen(),
      'GlobalSearchScreen': () => const GlobalSearchScreen(),
    };

    for (final entry in screens.entries) {
      testWidgets('${entry.key} renders populated data in dark mode without overflow',
          (tester) async {
        tester.view.physicalSize = const Size(360, 720);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final state = _buildPopulatedState();
        await tester.pumpWidget(_wrap(state, entry.value(), dark: true));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('FoodWaterScreen switches all 4 populated tabs cleanly at 360x720',
        (tester) async {
      tester.view.physicalSize = const Size(360, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final state = _buildPopulatedState();
      await tester.pumpWidget(_wrap(state, const FoodWaterScreen(), dark: true));
      await tester.pumpAndSettle();
      for (final tab in ['Water', 'Pantry', 'Care', 'Food']) {
        await tester.tap(find.text(tab));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'Failed on $tab tab');
      }
    });

    testWidgets('PetDetailScreen switches all 5 populated tabs cleanly at 360x720',
        (tester) async {
      tester.view.physicalSize = const Size(360, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final state = _buildPopulatedState();
      await tester.pumpWidget(
        _wrap(state, const PetDetailScreen(petId: 'p1'), dark: true),
      );
      await tester.pumpAndSettle();
      for (final tab in ['Health', 'Food', 'Diary', 'Visits', 'Overview']) {
        await tester.tap(find.text(tab));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'Failed on $tab tab');
      }
    });

    testWidgets('TodayScreen handles 1.3x accessibility font scaling cleanly',
        (tester) async {
      tester.view.physicalSize = const Size(360, 720);
      tester.view.devicePixelRatio = 1.0;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final state = _buildPopulatedState();
      await tester.pumpWidget(
        _wrap(state, TodayScreen(onNavigateTab: (_) {}), dark: true),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
