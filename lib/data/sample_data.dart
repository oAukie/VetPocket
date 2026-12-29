import '../models/dose_log.dart';
import '../models/medication.dart';
import '../models/pet.dart';
import '../models/vet_visit.dart';

class SampleDataBundle {
  final List<Pet> pets;
  final List<Medication> medications;
  final List<DoseLog> doseLogs;
  final List<VetVisit> vetVisits;

  const SampleDataBundle({
    required this.pets,
    required this.medications,
    required this.doseLogs,
    required this.vetVisits,
  });
}

SampleDataBundle buildSampleData() {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final todayKey = DoseLog.formatDateKey(today);
  final yesterdayKey = DoseLog.formatDateKey(today.subtract(const Duration(days: 1)));

  final pets = [
    Pet(
      id: 'sample-pet-milo',
      name: 'Milo',
      species: PetSpecies.dog,
      breed: 'Golden Retriever',
      birthDate: DateTime(now.year - 4, 3, 14),
      weightKg: 29.4,
      microchipId: '985141002394812',
      allergies: ['Penicillin', 'Chicken meal'],
      doNotGive: ['Ibuprofen', 'Xylitol treats'],
      vetClinicName: 'Green Meadow Veterinary Clinic',
      vetPhone: '(555) 234-8910',
      emergencyVetName: '24/7 Harbor Animal ER',
      emergencyVetPhone: '(555) 911-4422',
      notes: 'Takes morning pill best wrapped in pumpkin puree.',
      colorValue: 0xFF2A7B76,
      createdAt: now.subtract(const Duration(days: 90)),
    ),
    Pet(
      id: 'sample-pet-cleo',
      name: 'Cleo',
      species: PetSpecies.cat,
      breed: 'Domestic Shorthair',
      birthDate: DateTime(now.year - 6, 8, 2),
      weightKg: 4.3,
      microchipId: '900115000781234',
      allergies: ['Sulfonamides'],
      doNotGive: ['Permethrin flea drops'],
      vetClinicName: 'Green Meadow Veterinary Clinic',
      vetPhone: '(555) 234-8910',
      emergencyVetName: '24/7 Harbor Animal ER',
      emergencyVetPhone: '(555) 911-4422',
      notes: 'Shy at the clinic — bring her favorite fleece blanket.',
      colorValue: 0xFFD9822B,
      createdAt: now.subtract(const Duration(days: 60)),
    ),
    Pet(
      id: 'sample-pet-pip',
      name: 'Pip',
      species: PetSpecies.reptile,
      breed: 'Leopard Gecko',
      birthDate: DateTime(now.year - 2, 5, 20),
      weightKg: 0.068,
      microchipId: '',
      allergies: [],
      doNotGive: [],
      vetClinicName: 'Pacific Exotics Animal Care',
      vetPhone: '(555) 774-2090',
      emergencyVetName: 'Pacific Exotics Animal Care',
      emergencyVetPhone: '(555) 774-2090',
      notes: 'Calcium dusting with every other feeding.',
      colorValue: 0xFF5A8F7B,
      createdAt: now.subtract(const Duration(days: 30)),
    ),
  ];

  final medications = [
    Medication(
      id: 'sample-med-milo-apoquel',
      petId: 'sample-pet-milo',
      name: 'Apoquel',
      dosage: '16 mg',
      frequency: 'Twice daily',
      scheduleTimes: const ['08:00', '20:00'],
      startDate: today.subtract(const Duration(days: 30)),
      remainingDoses: 8,
      refillThreshold: 10,
      prescribedWeightKg: 29.0,
      instructions: 'Give with or without food for seasonal itching.',
      status: MedicationStatus.active,
      createdAt: now.subtract(const Duration(days: 30)),
    ),
    Medication(
      id: 'sample-med-milo-heartgard',
      petId: 'sample-pet-milo',
      name: 'Heartgard Plus',
      dosage: '1 chew (51-100 lb)',
      frequency: 'Monthly',
      scheduleTimes: const ['09:00'],
      startDate: today.subtract(const Duration(days: 20)),
      remainingDoses: 3,
      refillThreshold: 2,
      prescribedWeightKg: 29.0,
      instructions: 'Make sure he chews completely rather than swallowing whole.',
      status: MedicationStatus.active,
      createdAt: now.subtract(const Duration(days: 20)),
    ),
    Medication(
      id: 'sample-med-cleo-methimazole',
      petId: 'sample-pet-cleo',
      name: 'Methimazole Ear Gel',
      dosage: '2.5 mg (0.1 mL)',
      frequency: 'Twice daily',
      scheduleTimes: const ['07:30', '19:30'],
      startDate: today.subtract(const Duration(days: 14)),
      remainingDoses: 22,
      refillThreshold: 6,
      prescribedWeightKg: 4.3,
      instructions: 'Wear finger cot; alternate left and right inner ear.',
      status: MedicationStatus.active,
      createdAt: now.subtract(const Duration(days: 14)),
    ),
    Medication(
      id: 'sample-med-pip-calcium',
      petId: 'sample-pet-pip',
      name: 'Calcium + D3 Dust',
      dosage: '1 light pinch',
      frequency: 'Weekly',
      scheduleTimes: const ['18:00'],
      startDate: today.subtract(const Duration(days: 28)),
      remainingDoses: 4,
      refillThreshold: 5,
      prescribedWeightKg: 0.068,
      instructions: 'Lightly dust crickets before evening feeding.',
      status: MedicationStatus.active,
      createdAt: now.subtract(const Duration(days: 28)),
    ),
  ];

  final doseLogs = [
    DoseLog(
      id: 'sample-dose-1',
      medicationId: 'sample-med-milo-apoquel',
      petId: 'sample-pet-milo',
      dateKey: todayKey,
      scheduledSlot: '08:00',
      givenAt: DateTime(today.year, today.month, today.day, 8, 6),
      note: 'Given with breakfast.',
    ),
    DoseLog(
      id: 'sample-dose-2',
      medicationId: 'sample-med-milo-apoquel',
      petId: 'sample-pet-milo',
      dateKey: yesterdayKey,
      scheduledSlot: '08:00',
      givenAt: DateTime(today.year, today.month, today.day - 1, 8, 12),
    ),
    DoseLog(
      id: 'sample-dose-3',
      medicationId: 'sample-med-milo-apoquel',
      petId: 'sample-pet-milo',
      dateKey: yesterdayKey,
      scheduledSlot: '20:00',
      givenAt: DateTime(today.year, today.month, today.day - 1, 20, 4),
    ),
    DoseLog(
      id: 'sample-dose-4',
      medicationId: 'sample-med-cleo-methimazole',
      petId: 'sample-pet-cleo',
      dateKey: yesterdayKey,
      scheduledSlot: '07:30',
      givenAt: DateTime(today.year, today.month, today.day - 1, 7, 35),
    ),
    DoseLog(
      id: 'sample-dose-5',
      medicationId: 'sample-med-cleo-methimazole',
      petId: 'sample-pet-cleo',
      dateKey: yesterdayKey,
      scheduledSlot: '19:30',
      givenAt: DateTime(today.year, today.month, today.day - 1, 19, 41),
    ),
  ];

  final vetVisits = [
    VetVisit(
      id: 'sample-visit-1',
      petId: 'sample-pet-milo',
      clinicName: 'Green Meadow Veterinary Clinic',
      vetName: 'Dr. Elena Alvarez',
      reason: 'Allergy recheck & Apoquel refill',
      dateTime: DateTime(today.year, today.month, today.day + 4, 10, 30),
      cost: 85.00,
      notes: 'Ask about switching from twice daily to once daily for winter.',
      status: VetVisitStatus.upcoming,
      createdAt: now.subtract(const Duration(days: 5)),
    ),
    VetVisit(
      id: 'sample-visit-2',
      petId: 'sample-pet-cleo',
      clinicName: 'Green Meadow Veterinary Clinic',
      vetName: 'Dr. Marcus Chen',
      reason: 'Thyroid blood panel (T4 follow-up)',
      dateTime: DateTime(today.year, today.month, today.day + 12, 14, 0),
      cost: 145.00,
      notes: 'Confirm ear gel dosage is keeping T4 in target range.',
      status: VetVisitStatus.upcoming,
      createdAt: now.subtract(const Duration(days: 3)),
    ),
    VetVisit(
      id: 'sample-visit-3',
      petId: 'sample-pet-milo',
      clinicName: 'Green Meadow Veterinary Clinic',
      vetName: 'Dr. Elena Alvarez',
      reason: 'Annual wellness exam',
      dateTime: DateTime(today.year, today.month - 1, today.day, 11, 0),
      cost: 120.50,
      notes: 'Teeth look clean. Weight slightly up — keep evening walks at 30 min.',
      status: VetVisitStatus.completed,
      createdAt: now.subtract(const Duration(days: 35)),
    ),
  ];

  return SampleDataBundle(
    pets: pets,
    medications: medications,
    doseLogs: doseLogs,
    vetVisits: vetVisits,
  );
}
