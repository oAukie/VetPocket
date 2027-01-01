import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vet_pocket/data/species_presets.dart';
import 'package:vet_pocket/models/feeding_log.dart';
import 'package:vet_pocket/models/pet.dart';
import 'package:vet_pocket/models/pet_document.dart';
import 'package:vet_pocket/models/symptom_log.dart';
import 'package:vet_pocket/screens/activity_timeline_screen.dart';
import 'package:vet_pocket/screens/care_tasks_screen.dart';
import 'package:vet_pocket/screens/document_vault_screen.dart';
import 'package:vet_pocket/screens/dose_calendar_screen.dart';
import 'package:vet_pocket/screens/expenses_screen.dart';
import 'package:vet_pocket/screens/global_search_screen.dart';
import 'package:vet_pocket/screens/lock_screen.dart';
import 'package:vet_pocket/screens/meds_screen.dart';
import 'package:vet_pocket/screens/pets_screen.dart';
import 'package:vet_pocket/screens/routines_screen.dart';
import 'package:vet_pocket/screens/settings_screen.dart';
import 'package:vet_pocket/screens/sitter_mode_screen.dart';
import 'package:vet_pocket/screens/today_screen.dart';
import 'package:vet_pocket/screens/vet_contacts_screen.dart';
import 'package:vet_pocket/screens/visits_screen.dart';
import 'package:vet_pocket/services/backup_service.dart';
import 'package:vet_pocket/services/storage_health_service.dart';
import 'package:vet_pocket/state/app_state.dart';
import 'package:vet_pocket/theme/app_theme.dart';
import 'package:vet_pocket/widgets/adherence_heatmap.dart';
import 'package:vet_pocket/widgets/pet_avatar.dart';
import 'package:vet_pocket/widgets/restore_diff_dialog.dart';
import 'package:vet_pocket/widgets/whats_new_sheet.dart';

Widget _wrapScreen(
  AppState state,
  Widget child, {
  bool dark = false,
}) {
  return ChangeNotifierProvider<AppState>.value(
    value: state,
    child: MaterialApp(
      theme: dark ? AppTheme.dark() : AppTheme.light(),
      home: child,
    ),
  );
}

void main() {
  group('v0.6.4-beta StorageHealthService', () {
    test('formatBytes formats B, KB, MB, GB cleanly', () {
      expect(StorageHealthService.formatBytes(0), '0 B');
      expect(StorageHealthService.formatBytes(512), '512 B');
      expect(StorageHealthService.formatBytes(2048), '2.0 KB');
      expect(StorageHealthService.formatBytes(5 * 1024 * 1024), '5.0 MB');
    });

    test('scan and cleanOrphanedFiles remove only unreferenced files', () async {
      final tempDir = await Directory.systemTemp.createTemp('vetpocket_sh_');
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      final petPhotos = Directory(p.join(tempDir.path, 'pet_photos'));
      final symptomPhotos = Directory(p.join(tempDir.path, 'symptom_photos'));
      final petDocs = Directory(p.join(tempDir.path, 'pet_documents'));
      await petPhotos.create(recursive: true);
      await symptomPhotos.create(recursive: true);
      await petDocs.create(recursive: true);

      final keepPet = File(p.join(petPhotos.path, 'keep.jpg'))
        ..writeAsBytesSync(List.filled(128, 1));
      final orphanPet = File(p.join(petPhotos.path, 'orphan.jpg'))
        ..writeAsBytesSync(List.filled(256, 2));
      final keepSymptom = File(p.join(symptomPhotos.path, 'sym.jpg'))
        ..writeAsBytesSync(List.filled(64, 3));
      final keepDoc = File(p.join(petDocs.path, 'vax.pdf'))
        ..writeAsBytesSync(List.filled(512, 4));
      final orphanDoc = File(p.join(petDocs.path, 'old.pdf'))
        ..writeAsBytesSync(List.filled(1024, 5));

      final pets = [
        Pet(
          id: 'p1',
          name: 'Milo',
          species: PetSpecies.dog,
          colorValue: 0xFF1F6E6C,
          photoPath: keepPet.path,
          createdAt: DateTime(2026, 1, 1),
        ),
      ];
      final symptoms = [
        SymptomLog(
          id: 's1',
          petId: 'p1',
          tags: const ['Coughing'],
          severity: 2,
          photoPath: keepSymptom.path,
          recordedAt: DateTime(2026, 1, 2),
        ),
      ];
      final docs = [
        PetDocument(
          id: 'd1',
          petId: 'p1',
          title: 'Rabies',
          filePath: keepDoc.path,
          fileName: 'vax.pdf',
          addedAt: DateTime(2026, 1, 3),
        ),
      ];

      final report = await StorageHealthService.scan(
        pets: pets,
        symptomLogs: symptoms,
        documents: docs,
        baseDir: tempDir,
      );
      expect(report.totalFiles, 5);
      expect(report.orphanedCount, 2);
      expect(report.orphanedBytes, 1280);
      expect(report.hasOrphans, isTrue);

      final result = await StorageHealthService.cleanOrphanedFiles(
        pets: pets,
        symptomLogs: symptoms,
        documents: docs,
        baseDir: tempDir,
      );
      expect(result.deletedCount, 2);
      expect(result.bytesFreed, 1280);
      expect(await keepPet.exists(), isTrue);
      expect(await keepSymptom.exists(), isTrue);
      expect(await keepDoc.exists(), isTrue);
      expect(await orphanPet.exists(), isFalse);
      expect(await orphanDoc.exists(), isFalse);
    });
  });

  group('v0.6.5-beta SpeciesPresets', () {
    test('every PetSpecies has complete preset with valid feeding unit', () {
      for (final species in PetSpecies.values) {
        final preset = SpeciesPresets.forSpecies(species);
        expect(preset.species, species);
        expect(FeedingLog.commonUnits, contains(preset.typicalFeedingUnit));
        expect(preset.careTaskPresets, isNotEmpty);
        expect(preset.symptomWatchOuts, isNotEmpty);
        expect(preset.habitatRoutineTip.trim(), isNotEmpty);
      }
    });
  });

  group('v0.6.2-beta PetAvatar.fileExistsCached', () {
    test('caches existence and invalidates cleanly', () async {
      final tempDir = await Directory.systemTemp.createTemp('vetpocket_av_');
      addTearDown(() async {
        PetAvatar.clearCache();
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      final file = File(p.join(tempDir.path, 'pic.png'));
      PetAvatar.clearCache();
      expect(PetAvatar.fileExistsCached(file.path), isFalse);
      expect(PetAvatar.fileExistsCached(''), isFalse);

      await file.writeAsBytes([1, 2, 3]);
      // Still cached false until invalidated
      expect(PetAvatar.fileExistsCached(file.path), isFalse);
      PetAvatar.invalidatePath(file.path);
      expect(PetAvatar.fileExistsCached(file.path), isTrue);
    });
  });

  group('v0.6.4-beta Async Backup Isolate Codec', () {
    test('encodeBackupAsync and decodeBackupAsync round-trip cleanly', () async {
      final now = DateTime(2027, 1, 1, 8, 0);
      final bundle = BackupBundle(
        formatVersion: 5,
        appVersion: '0.7.0-beta',
        exportedAt: now,
        ownerName: 'Alex',
        usePounds: true,
        pets: [
          Pet(
            id: 'p1',
            name: 'Luna',
            species: PetSpecies.cat,
            colorValue: 0xFF8C6BB1,
            createdAt: now,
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
      final raw = await BackupService.encodeBackupAsync(bundle);
      final decoded = await BackupService.decodeBackupAsync(raw);
      expect(decoded.ownerName, 'Alex');
      expect(decoded.pets.length, 1);
      expect(decoded.pets.first.name, 'Luna');
    });
  });

  group('v0.7.0-beta Screen Smoke Tests (Light & Dark, 360x720)', () {
    final screens = <String, Widget Function()>{
      'TodayScreen': () => TodayScreen(onNavigateTab: (_) {}),
      'PetsScreen': () => const PetsScreen(),
      'MedsScreen': () => const MedsScreen(),
      'VisitsScreen': () => const VisitsScreen(),
      'ExpensesScreen': () => const ExpensesScreen(),
      'DoseCalendarScreen': () => const DoseCalendarScreen(),
      'RoutinesScreen': () => const RoutinesScreen(),
      'SitterModeScreen': () => const SitterModeScreen(),
      'VetContactsScreen': () => const VetContactsScreen(),
      'CareTasksScreen': () => const CareTasksScreen(),
      'DocumentVaultScreen': () => const DocumentVaultScreen(),
      'ActivityTimelineScreen': () => const ActivityTimelineScreen(),
      'GlobalSearchScreen': () => const GlobalSearchScreen(),
      'SettingsScreen': () => const SettingsScreen(),
      'LockScreen': () => const LockScreen(),
    };

    for (final entry in screens.entries) {
      testWidgets('${entry.key} renders in light mode without errors', (tester) async {
        tester.view.physicalSize = const Size(360, 720);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final state = AppState();
        await tester.pumpWidget(_wrapScreen(state, entry.value()));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });

      testWidgets('${entry.key} renders in dark mode without errors', (tester) async {
        tester.view.physicalSize = const Size(360, 720);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final state = AppState();
        await tester.pumpWidget(_wrapScreen(state, entry.value(), dark: true));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('AdherenceHeatmap, showWhatsNewSheet, and showRestoreDiffDialog render cleanly',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final state = AppState();
      final emptyBundle = state.buildBackupBundle();
      await tester.pumpWidget(
        _wrapScreen(
          state,
          Builder(
            builder: (ctx) => Scaffold(
              body: Column(
                children: [
                  AdherenceHeatmap(
                    countsByDay: {
                      '2026-12-29': 0,
                      '2026-12-30': 1,
                      '2026-12-31': 2,
                      '2027-01-01': 3,
                    },
                  ),
                  TextButton(
                    onPressed: () => showWhatsNewSheet(ctx),
                    child: const Text('Open WhatsNew'),
                  ),
                  TextButton(
                    onPressed: () => showRestoreDiffDialog(ctx, bundle: emptyBundle),
                    child: const Text('Open RestoreDiff'),
                  ),
                ],
              ),
            ),
          ),
          dark: true,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Open WhatsNew'));
      await tester.pumpAndSettle();
      expect(find.text('Got it!'), findsOneWidget);
      await tester.tap(find.text('Got it!'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Open RestoreDiff'));
      await tester.pumpAndSettle();
      expect(find.text('Cancel'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
