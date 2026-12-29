import 'package:flutter_test/flutter_test.dart';
import 'package:vet_pocket/models/dose_log.dart';
import 'package:vet_pocket/models/medication.dart';
import 'package:vet_pocket/models/pet.dart';
import 'package:vet_pocket/models/vet_visit.dart';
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

  group('Medication model', () {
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
        prescribedWeightKg: 29.0,
        createdAt: DateTime.now(),
      );

      expect(med.isLowRefill, isTrue);
      expect(med.estimatedDaysLeft, 4);
      expect(med.isDueToday, isTrue);

      final restored = Medication.fromMap(med.toMap());
      expect(restored.scheduleTimes, ['08:00', '20:00']);
      expect(restored.prescribedWeightKg, 29.0);
    });
  });

  group('DoseLog & VetVisit models', () {
    test('formats date keys with zero padding', () {
      expect(DoseLog.formatDateKey(DateTime(2026, 3, 5)), '2026-03-05');
    });

    test('identifies upcoming vs completed vet visits', () {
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

      final completed = futureVisit.copyWith(status: VetVisitStatus.completed);
      expect(completed.isUpcoming, isFalse);
      expect(VetVisit.fromMap(completed.toMap()).cost, 95.5);
    });
  });

  group('Safety alert matching', () {
    test('flags medicine names matching allergies or Do Not Give items', () {
      final state = AppState();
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
      expect(
        state.safetyMatchesForMedication(pet, 'Permethrin Spot-On'),
        contains('Do Not Give: Permethrin'),
      );
      expect(state.safetyMatchesForMedication(pet, 'Methimazole'), isEmpty);
    });
  });
}
