import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vet_pocket/models/care_task.dart';
import 'package:vet_pocket/models/dose_log.dart';
import 'package:vet_pocket/models/medication.dart';
import 'package:vet_pocket/models/pet.dart';
import 'package:vet_pocket/models/pet_document.dart';
import 'package:vet_pocket/models/routine_bundle.dart';
import 'package:vet_pocket/models/symptom_log.dart';
import 'package:vet_pocket/models/vet_contact.dart';
import 'package:vet_pocket/services/backup_service.dart';
import 'package:vet_pocket/services/message_template_service.dart';
import 'package:vet_pocket/services/update_service.dart';

void main() {
  group('v0.4.2-beta Flexible Med Schedules & Skip Today', () {
    test('evaluates weekdays, intervalDays, and Every other day properly', () {
      // Monday Dec 28, 2026
      final start = DateTime(2026, 12, 28);
      final mwf = Medication(
        id: 'm1',
        petId: 'p1',
        name: 'Apoquel',
        dosage: '16 mg',
        frequency: 'Once daily',
        weekdays: const [1, 3, 5], // Mon, Wed, Fri
        startDate: start,
        createdAt: start,
      );
      expect(mwf.isDueOn(DateTime(2026, 12, 28)), isTrue); // Mon
      expect(mwf.isDueOn(DateTime(2026, 12, 29)), isFalse); // Tue
      expect(mwf.isDueOn(DateTime(2026, 12, 30)), isTrue); // Wed
      expect(mwf.scheduleBadgeLabel, 'Mon/Wed/Fri');

      final eod = mwf.copyWith(
        weekdays: const [],
        intervalDays: 2,
        frequency: 'Every other day',
      );
      expect(eod.isDueOn(DateTime(2026, 12, 28)), isTrue); // day 0
      expect(eod.isDueOn(DateTime(2026, 12, 29)), isFalse); // day 1
      expect(eod.isDueOn(DateTime(2026, 12, 30)), isTrue); // day 2
      expect(eod.scheduleBadgeLabel, 'Every 2d');

      final restored = Medication.fromMap(eod.copyWith(taperNote: 'Halve after 7d').toMap());
      expect(restored.intervalDays, 2);
      expect(restored.taperNote, 'Halve after 7d');
    });

    test('DoseLog round-trips skipped and skipReason cleanly', () {
      final log = DoseLog(
        id: 'dl1',
        medicationId: 'm1',
        petId: 'p1',
        dateKey: '2026-12-29',
        scheduledSlot: '08:00',
        givenAt: DateTime(2026, 12, 29, 8, 15),
        skipped: true,
        skipReason: 'Vet said pause',
      );
      final back = DoseLog.fromMap(log.toMap());
      expect(back.skipped, isTrue);
      expect(back.skipReason, 'Vet said pause');
    });
  });

  group('v0.4.3–v0.4.5 VetContact, CareTask, RoutineBundle & Templates', () {
    test('round-trips VetContact, CareTask, and RoutineBundle', () {
      const contact = VetContact(
        id: 'c1',
        name: 'Oak Street Vet',
        category: ContactCategory.primaryVet,
        phone: '555-0199',
        hours: '8am–6pm',
      );
      expect(VetContact.fromMap(contact.toMap()).name, 'Oak Street Vet');

      final task = CareTask(
        id: 't1',
        petId: 'p1',
        title: 'Heartworm chew',
        category: CareTaskCategory.heartworm,
        intervalDays: 30,
        nextDueAt: DateTime.now().subtract(const Duration(days: 2)),
      );
      expect(task.isOverdue, isTrue);
      expect(CareTask.fromMap(task.toMap()).title, 'Heartworm chew');

      const routine = RoutineBundle(
        id: 'r1',
        name: 'Morning Care',
        petId: 'p1',
        timeOfDay: 'morning',
        medicationIds: ['m1', 'm2'],
        includeMeal: true,
        defaultFoodName: 'Kibble',
        defaultFoodAmount: 1.5,
        defaultFoodUnit: 'cups',
        includeWater: true,
      );
      final rb = RoutineBundle.fromMap(routine.toMap());
      expect(rb.medicationIds, ['m1', 'm2']);
      expect(rb.defaultFoodAmount, 1.5);
    });

    test('MessageTemplateService builds refill and appointment messages', () {
      final pet = Pet(
        id: 'p1',
        name: 'Nova',
        species: PetSpecies.dog,
        breed: 'Lab',
        colorValue: 0xFF2A7B76,
        allergies: const ['Penicillin'],
        vetClinicName: 'Oak Vet',
        createdAt: DateTime(2026, 1, 1),
      );
      final med = Medication(
        id: 'm1',
        petId: 'p1',
        name: 'Carprofen',
        dosage: '25 mg',
        frequency: 'Once daily',
        remainingDoses: 3,
        startDate: DateTime(2026, 1, 1),
        createdAt: DateTime(2026, 1, 1),
      );
      final msg = MessageTemplateService.buildRefillRequest(
        pet: pet,
        medication: med,
        ownerName: 'Alex',
        formattedWeight: '45.0 lb',
      );
      expect(msg, contains('Oak Vet'));
      expect(msg, contains('Nova'));
      expect(msg, contains('Carprofen'));
      expect(msg, contains('Penicillin'));
      expect(msg, contains('Alex'));
    });
  });

  group('v0.5.0-beta Full ZIP Media Backup & Semver', () {
    test('encodes and decodes ZIP backup with real media file remapping', () async {
      final tempDir = await Directory.systemTemp.createTemp('vp_zip_test_');
      try {
        final photoFile = File('${tempDir.path}/nova.jpg');
        await photoFile.writeAsBytes([1, 2, 3, 4, 5]);

        final docFile = File('${tempDir.path}/lab.pdf');
        await docFile.writeAsBytes([9, 8, 7, 6]);

        final bundle = BackupBundle(
          formatVersion: 5,
          appVersion: '0.5.0-beta',
          exportedAt: DateTime(2026, 12, 29),
          ownerName: 'Alex',
          usePounds: true,
          pets: [
            Pet(
              id: 'p1',
              name: 'Nova',
              species: PetSpecies.cat,
              colorValue: 0xFF2A7B76,
              photoPath: photoFile.path,
              createdAt: DateTime(2026, 12, 29),
            ),
          ],
          medications: const [],
          doseLogs: const [],
          vetVisits: const [],
          vaccinations: const [],
          weightLogs: const [],
          symptomLogs: [
            SymptomLog(
              id: 's1',
              petId: 'p1',
              tags: const ['Itching'],
              severity: 2,
              photoPath: photoFile.path,
              recordedAt: DateTime(2026, 12, 29),
            ),
          ],
          visitPrepItems: const [],
          expenses: const [],
          documents: [
            PetDocument(
              id: 'd1',
              petId: 'p1',
              title: 'Lab Report',
              filePath: docFile.path,
              fileName: 'lab.pdf',
              mimeType: 'application/pdf',
              addedAt: DateTime(2026, 12, 29),
            ),
          ],
          vetContacts: const [
            VetContact(id: 'c1', name: 'City Vet', phone: '555-1234'),
          ],
          careTasks: [
            CareTask(id: 't1', petId: 'p1', title: 'Nail Trim', intervalDays: 21),
          ],
          routineBundles: const [
            RoutineBundle(id: 'r1', name: 'Morning', petId: 'p1'),
          ],
        );

        final zipBytes = await BackupService.encodeZipBytes(bundle);
        final restoreDir = Directory('${tempDir.path}/restored');
        await restoreDir.create();
        final decoded = await BackupService.decodeZipBytes(
          zipBytes: zipBytes,
          targetDocsDir: restoreDir.path,
        );

        expect(decoded.formatVersion, 5);
        expect(decoded.vetContacts, hasLength(1));
        expect(decoded.careTasks, hasLength(1));
        expect(decoded.routineBundles, hasLength(1));
        expect(File(decoded.pets.first.photoPath).existsSync(), isTrue);
        expect(File(decoded.documents.first.filePath).existsSync(), isTrue);
        expect(await File(decoded.documents.first.filePath).readAsBytes(), [9, 8, 7, 6]);
      } finally {
        await tempDir.delete(recursive: true);
      }
    });

    test('v0.5.0-beta sorts newer than v0.4.0-beta', () {
      expect(
        AppVersion.tryParse('v0.5.0-beta')!
            .isNewerThan(AppVersion.tryParse('v0.4.0-beta')!),
        isTrue,
      );
    });
  });
}
