import 'package:flutter_test/flutter_test.dart';
import 'package:vet_pocket/models/expense_entry.dart';
import 'package:vet_pocket/models/pet.dart';
import 'package:vet_pocket/models/pet_document.dart';
import 'package:vet_pocket/services/app_lock_service.dart';
import 'package:vet_pocket/services/backup_service.dart';
import 'package:vet_pocket/services/expense_export_service.dart';
import 'package:vet_pocket/services/notification_service.dart';
import 'package:vet_pocket/services/update_service.dart';

void main() {
  group('v0.3.2-beta Pet photoPath & v0.3.3-beta mute toggle', () {
    test('round-trips photoPath and notificationsMuted safely', () {
      final pet = Pet(
        id: 'p1',
        name: 'Nova',
        species: PetSpecies.cat,
        colorValue: 0xFF2A7B76,
        photoPath: '/data/pet_photos/nova.jpg',
        notificationsMuted: true,
        createdAt: DateTime(2026, 12, 29),
      );
      final restored = Pet.fromMap(pet.toMap());
      expect(restored.photoPath, '/data/pet_photos/nova.jpg');
      expect(restored.notificationsMuted, isTrue);

      // Backward compatibility for older DB/backup maps without new columns
      final legacy = Pet.fromMap({
        'id': 'p2',
        'name': 'Rex',
        'species': 'dog',
        'color_value': 0xFF2A7B76,
        'created_at': DateTime(2026, 1, 1).toIso8601String(),
      });
      expect(legacy.photoPath, '');
      expect(legacy.notificationsMuted, isFalse);
    });

    test('filters muted pets and encodes quick-action payloads', () {
      final p1 = Pet(
        id: 'p1',
        name: 'Milo',
        species: PetSpecies.dog,
        colorValue: 0xFF2A7B76,
        notificationsMuted: false,
        createdAt: DateTime(2026, 1, 1),
      );
      final p2 = p1.copyWith(id: 'p2', name: 'Quiet', notificationsMuted: true);
      expect(NotificationService.unmutedPetIds([p1, p2]), {'p1'});
      expect(
        NotificationService.encodeDosePayload(
          medicationId: 'm1',
          petId: 'p1',
          slot: '08:00',
        ),
        'dose|m1|p1|08:00',
      );
      expect(
        NotificationService.encodeMealPayload(petId: 'p1', slot: '18:30'),
        'meal|p1|18:30',
      );
    });
  });

  group('v0.3.4-beta PetDocument & v0.4.0-beta formatVersion 4 backup', () {
    test('serializes PetDocument and detects PDF/image helpers', () {
      final pdfDoc = PetDocument(
        id: 'd1',
        petId: 'p1',
        title: 'Annual Bloodwork',
        category: DocumentCategory.labResult,
        filePath: '/docs/bloodwork.pdf',
        fileName: 'bloodwork.pdf',
        mimeType: 'application/pdf',
        fileSizeBytes: 2048,
        notes: 'All values normal',
        addedAt: DateTime(2026, 12, 29, 10, 0),
      );
      final back = PetDocument.fromMap(pdfDoc.toMap());
      expect(back.title, 'Annual Bloodwork');
      expect(back.category, DocumentCategory.labResult);
      expect(back.isPdf, isTrue);
      expect(back.isImage, isFalse);
      expect(back.fileSizeLabel, '2.0 KB');

      final imgDoc = pdfDoc.copyWith(
        fileName: 'xray.png',
        mimeType: 'image/png',
        fileSizeBytes: 2 * 1024 * 1024,
      );
      expect(imgDoc.isImage, isTrue);
      expect(imgDoc.fileSizeLabel, '2.0 MB');
    });

    test('round-trips formatVersion 4 backup with documents', () {
      final doc = PetDocument(
        id: 'd1',
        petId: 'p1',
        title: 'Rabies Certificate',
        category: DocumentCategory.vaccineRecord,
        filePath: '/docs/rabies.pdf',
        fileName: 'rabies.pdf',
        mimeType: 'application/pdf',
        fileSizeBytes: 4096,
        addedAt: DateTime(2026, 12, 29),
      );
      final bundle = BackupBundle(
        formatVersion: 4,
        appVersion: '0.4.0-beta',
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
        documents: [doc],
      );
      final decoded = BackupService.decodeBackup(BackupService.encodeBackup(bundle));
      expect(decoded.formatVersion, 4);
      expect(decoded.documents, hasLength(1));
      expect(decoded.totalRecords, 1);
      expect(decoded.documents.first.title, 'Rabies Certificate');
    });
  });

  group('v0.3.6-beta Expense CSV Export', () {
    test('escapes commas/quotes and distinguishes vet visit entries', () {
      final csv = ExpenseExportService.buildCsv(
        expenses: [
          ExpenseEntry(
            id: 'visit-1',
            petId: 'p1',
            category: ExpenseCategory.vetVisit,
            title: 'Checkup, Annual',
            amount: 120.5,
            date: DateTime(2026, 12, 15),
            notes: 'Dr. "Smith"',
          ),
          ExpenseEntry(
            id: 'exp-1',
            petId: 'p1',
            category: ExpenseCategory.medicine,
            title: 'Refill',
            amount: 42.0,
            date: DateTime(2026, 12, 20),
          ),
        ],
        petNameFor: (id) => 'Nova',
      );
      expect(csv, contains('Date,Pet,Category,Title,Amount,Notes,Source'));
      expect(csv, contains('"Checkup, Annual"'));
      expect(csv, contains('"Dr. ""Smith"""'));
      expect(csv, contains('Vet Visit'));
      expect(csv, contains('Manual'));
    });
  });

  group('v0.4.0-beta AppLockService & beta semver', () {
    test('validates, hashes, and verifies salted PINs', () {
      expect(AppLockService.isValidPin('1234'), isTrue);
      expect(AppLockService.isValidPin('12345678'), isTrue);
      expect(AppLockService.isValidPin('123'), isFalse);
      expect(AppLockService.isValidPin('12ab'), isFalse);

      final salt = AppLockService.generateSalt();
      final hash = AppLockService.hashPin('2468', salt);
      expect(
        AppLockService.verifyPin(pin: '2468', salt: salt, expectedHash: hash),
        isTrue,
      );
      expect(
        AppLockService.verifyPin(pin: '0000', salt: salt, expectedHash: hash),
        isFalse,
      );
    });

    test('v0.4.0-beta sorts newer than v0.3.1 and v0.3.1-beta', () {
      final v031 = AppVersion.tryParse('v0.3.1')!;
      final v031Beta = AppVersion.tryParse('v0.3.1-beta')!;
      final v040Beta = AppVersion.tryParse('v0.4.0-beta')!;
      expect(v040Beta.isNewerThan(v031), isTrue);
      expect(v040Beta.isNewerThan(v031Beta), isTrue);
    });
  });
}
