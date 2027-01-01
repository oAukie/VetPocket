import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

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
import '../theme/app_theme.dart';

class BackupBundle {
  final int formatVersion;
  final String appVersion;
  final DateTime exportedAt;
  final String ownerName;
  final bool usePounds;
  final List<Pet> pets;
  final List<Medication> medications;
  final List<DoseLog> doseLogs;
  final List<VetVisit> vetVisits;
  final List<Vaccination> vaccinations;
  final List<WeightLog> weightLogs;
  final List<SymptomLog> symptomLogs;
  final List<VisitPrepItem> visitPrepItems;
  final List<ExpenseEntry> expenses;
  final List<FeedingLog> feedingLogs;
  final List<WaterLog> waterLogs;
  final List<FoodSupply> foodSupplies;
  final List<FeedingGoal> feedingGoals;
  final List<CareLog> careLogs;
  final List<PetDocument> documents;
  final List<VetContact> vetContacts;
  final List<CareTask> careTasks;
  final List<RoutineBundle> routineBundles;

  const BackupBundle({
    this.formatVersion = 5,
    required this.appVersion,
    required this.exportedAt,
    required this.ownerName,
    required this.usePounds,
    required this.pets,
    required this.medications,
    required this.doseLogs,
    required this.vetVisits,
    required this.vaccinations,
    required this.weightLogs,
    required this.symptomLogs,
    required this.visitPrepItems,
    required this.expenses,
    this.feedingLogs = const [],
    this.waterLogs = const [],
    this.foodSupplies = const [],
    this.feedingGoals = const [],
    this.careLogs = const [],
    this.documents = const [],
    this.vetContacts = const [],
    this.careTasks = const [],
    this.routineBundles = const [],
  });

  int get totalRecords =>
      pets.length +
      medications.length +
      doseLogs.length +
      vetVisits.length +
      vaccinations.length +
      weightLogs.length +
      symptomLogs.length +
      visitPrepItems.length +
      expenses.length +
      feedingLogs.length +
      waterLogs.length +
      foodSupplies.length +
      feedingGoals.length +
      careLogs.length +
      documents.length +
      vetContacts.length +
      careTasks.length +
      routineBundles.length;

  Map<String, dynamic> toJson() => {
        'app': AppConstants.appName,
        'format_version': formatVersion,
        'app_version': appVersion,
        'exported_at': exportedAt.toIso8601String(),
        'owner_name': ownerName,
        'use_pounds': usePounds,
        'pets': pets.map((e) => e.toMap()).toList(),
        'medications': medications.map((e) => e.toMap()).toList(),
        'dose_logs': doseLogs.map((e) => e.toMap()).toList(),
        'vet_visits': vetVisits.map((e) => e.toMap()).toList(),
        'vaccinations': vaccinations.map((e) => e.toMap()).toList(),
        'weight_logs': weightLogs.map((e) => e.toMap()).toList(),
        'symptom_logs': symptomLogs.map((e) => e.toMap()).toList(),
        'visit_prep_items': visitPrepItems.map((e) => e.toMap()).toList(),
        'expenses': expenses.map((e) => e.toMap()).toList(),
        'feeding_logs': feedingLogs.map((e) => e.toMap()).toList(),
        'water_logs': waterLogs.map((e) => e.toMap()).toList(),
        'food_supplies': foodSupplies.map((e) => e.toMap()).toList(),
        'feeding_goals': feedingGoals.map((e) => e.toMap()).toList(),
        'care_logs': careLogs.map((e) => e.toMap()).toList(),
        'pet_documents': documents.map((e) => e.toMap()).toList(),
        'vet_contacts': vetContacts.map((e) => e.toMap()).toList(),
        'care_tasks': careTasks.map((e) => e.toMap()).toList(),
        'routine_bundles': routineBundles.map((e) => e.toMap()).toList(),
      };

  static BackupBundle fromJson(Map<String, dynamic> json) {
    List<T> parseList<T>(String key, T Function(Map<String, dynamic>) mapper) {
      final raw = json[key];
      if (raw is! List) return <T>[];
      return raw
          .whereType<Map>()
          .map((m) => mapper(Map<String, dynamic>.from(m)))
          .toList();
    }

    return BackupBundle(
      formatVersion: (json['format_version'] as num?)?.toInt() ?? 1,
      appVersion: (json['app_version'] as String?) ?? 'unknown',
      exportedAt: DateTime.tryParse((json['exported_at'] as String?) ?? '') ??
          DateTime.now(),
      ownerName: (json['owner_name'] as String?) ?? '',
      usePounds: (json['use_pounds'] as bool?) ?? true,
      pets: parseList('pets', Pet.fromMap),
      medications: parseList('medications', Medication.fromMap),
      doseLogs: parseList('dose_logs', DoseLog.fromMap),
      vetVisits: parseList('vet_visits', VetVisit.fromMap),
      vaccinations: parseList('vaccinations', Vaccination.fromMap),
      weightLogs: parseList('weight_logs', WeightLog.fromMap),
      symptomLogs: parseList('symptom_logs', SymptomLog.fromMap),
      visitPrepItems: parseList('visit_prep_items', VisitPrepItem.fromMap),
      expenses: parseList('expenses', ExpenseEntry.fromMap),
      feedingLogs: parseList('feeding_logs', FeedingLog.fromMap),
      waterLogs: parseList('water_logs', WaterLog.fromMap),
      foodSupplies: parseList('food_supplies', FoodSupply.fromMap),
      feedingGoals: parseList('feeding_goals', FeedingGoal.fromMap),
      careLogs: parseList('care_logs', CareLog.fromMap),
      documents: parseList('pet_documents', PetDocument.fromMap),
      vetContacts: parseList('vet_contacts', VetContact.fromMap),
      careTasks: parseList('care_tasks', CareTask.fromMap),
      routineBundles: parseList('routine_bundles', RoutineBundle.fromMap),
    );
  }
}

class BackupService {
  static String encodeBackup(BackupBundle bundle) {
    const encoder = JsonEncoder.withIndent('  ');
    return encoder.convert(bundle.toJson());
  }

  static BackupBundle decodeBackup(String rawJson) {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map) {
      throw const FormatException('Backup file must be a JSON object.');
    }
    final map = Map<String, dynamic>.from(decoded);
    if (map['app'] != AppConstants.appName && !map.containsKey('pets')) {
      throw const FormatException('This file does not look like a VetPocket backup.');
    }
    return BackupBundle.fromJson(map);
  }

  /// Off-main-thread JSON encoding via `compute()` to prevent UI jank on large histories.
  static Future<String> encodeBackupAsync(BackupBundle bundle) {
    return compute(_encodeBackupMapIsolate, bundle.toJson());
  }

  /// Off-main-thread JSON decoding via `compute()` to prevent UI jank on large backups.
  static Future<BackupBundle> decodeBackupAsync(String rawJson) async {
    final map = await compute(_decodeBackupToMapIsolate, rawJson);
    return BackupBundle.fromJson(map);
  }

  /// Encodes a full `.zip` archive containing `backup.json` plus any existing
  /// local media files (pet photos, symptom photos, document vault files).
  static Future<List<int>> encodeZipBytes(BackupBundle bundle) async {
    final archive = Archive();
    final remappedPets = <Pet>[];
    final remappedSymptoms = <SymptomLog>[];
    final remappedDocs = <PetDocument>[];
    final addedPaths = <String, String>{};

    Future<String> addMediaFile(String originalPath, String folder) async {
      if (originalPath.isEmpty) return '';
      if (addedPaths.containsKey(originalPath)) {
        return addedPaths[originalPath]!;
      }
      final file = File(originalPath);
      if (!await file.exists()) return originalPath;
      final base = p.basename(originalPath);
      final archiveName = 'media/$folder/$base';
      final bytes = await file.readAsBytes();
      archive.addFile(ArchiveFile(archiveName, bytes.length, bytes));
      addedPaths[originalPath] = archiveName;
      return archiveName;
    }

    for (final pet in bundle.pets) {
      final ref = await addMediaFile(pet.photoPath, 'pet_photos');
      remappedPets.add(pet.copyWith(photoPath: ref));
    }
    for (final s in bundle.symptomLogs) {
      final ref = await addMediaFile(s.photoPath, 'symptom_photos');
      remappedSymptoms.add(s.copyWith(photoPath: ref));
    }
    for (final d in bundle.documents) {
      final ref = await addMediaFile(d.filePath, 'pet_documents');
      remappedDocs.add(d.copyWith(filePath: ref));
    }

    final jsonBundle = BackupBundle(
      formatVersion: bundle.formatVersion,
      appVersion: bundle.appVersion,
      exportedAt: bundle.exportedAt,
      ownerName: bundle.ownerName,
      usePounds: bundle.usePounds,
      pets: remappedPets,
      medications: bundle.medications,
      doseLogs: bundle.doseLogs,
      vetVisits: bundle.vetVisits,
      vaccinations: bundle.vaccinations,
      weightLogs: bundle.weightLogs,
      symptomLogs: remappedSymptoms,
      visitPrepItems: bundle.visitPrepItems,
      expenses: bundle.expenses,
      feedingLogs: bundle.feedingLogs,
      waterLogs: bundle.waterLogs,
      foodSupplies: bundle.foodSupplies,
      feedingGoals: bundle.feedingGoals,
      careLogs: bundle.careLogs,
      documents: remappedDocs,
      vetContacts: bundle.vetContacts,
      careTasks: bundle.careTasks,
      routineBundles: bundle.routineBundles,
    );

    final jsonBytes = utf8.encode(encodeBackup(jsonBundle));
    archive.addFile(ArchiveFile('backup.json', jsonBytes.length, jsonBytes));
    return ZipEncoder().encode(archive);
  }

  /// Decodes a `.zip` backup archive, extracts media files into [targetDocsDir],
  /// and remaps relative archive paths back to local device file paths.
  static Future<BackupBundle> decodeZipBytes({
    required List<int> zipBytes,
    required String targetDocsDir,
  }) async {
    final archive = ZipDecoder().decodeBytes(zipBytes);
    ArchiveFile? jsonEntry;
    final extractedMap = <String, String>{};

    for (final file in archive) {
      if (!file.isFile) continue;
      if (file.name == 'backup.json') {
        jsonEntry = file;
        continue;
      }
      if (file.name.startsWith('media/')) {
        // Prevent path traversal
        final normalized = p.normalize(file.name);
        if (normalized.startsWith('..') || p.isAbsolute(normalized)) continue;
        final relative = normalized.replaceFirst('media/', '');
        final dest = p.join(targetDocsDir, relative);
        final outFile = File(dest);
        await outFile.parent.create(recursive: true);
        final content = file.content as List<int>;
        await outFile.writeAsBytes(content);
        extractedMap[file.name] = dest;
      }
    }

    if (jsonEntry == null) {
      throw const FormatException('ZIP backup is missing backup.json.');
    }
    final rawJson = utf8.decode(jsonEntry.content as List<int>);
    final parsed = decodeBackup(rawJson);

    String remap(String path) => extractedMap[path] ?? path;

    return BackupBundle(
      formatVersion: parsed.formatVersion,
      appVersion: parsed.appVersion,
      exportedAt: parsed.exportedAt,
      ownerName: parsed.ownerName,
      usePounds: parsed.usePounds,
      pets: parsed.pets.map((p) => p.copyWith(photoPath: remap(p.photoPath))).toList(),
      medications: parsed.medications,
      doseLogs: parsed.doseLogs,
      vetVisits: parsed.vetVisits,
      vaccinations: parsed.vaccinations,
      weightLogs: parsed.weightLogs,
      symptomLogs: parsed.symptomLogs
          .map((s) => s.copyWith(photoPath: remap(s.photoPath)))
          .toList(),
      visitPrepItems: parsed.visitPrepItems,
      expenses: parsed.expenses,
      feedingLogs: parsed.feedingLogs,
      waterLogs: parsed.waterLogs,
      foodSupplies: parsed.foodSupplies,
      feedingGoals: parsed.feedingGoals,
      careLogs: parsed.careLogs,
      documents: parsed.documents
          .map((d) => d.copyWith(filePath: remap(d.filePath)))
          .toList(),
      vetContacts: parsed.vetContacts,
      careTasks: parsed.careTasks,
      routineBundles: parsed.routineBundles,
    );
  }

  static Future<String> exportAndShare(BackupBundle bundle) async {
    final dir = await getTemporaryDirectory();
    final stamp = DateTime.now().toIso8601String().split('T').first;
    final path = p.join(dir.path, 'vetpocket-backup-$stamp.json');
    final file = File(path);
    await file.writeAsString(await encodeBackupAsync(bundle));

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(path, mimeType: 'application/json')],
        subject: 'VetPocket Backup ($stamp)',
        text: 'VetPocket offline backup exported on $stamp '
            '(${bundle.pets.length} pets, ${bundle.medications.length} meds, '
            '${bundle.careTasks.length} tasks, ${bundle.vetContacts.length} contacts).',
      ),
    );
    return path;
  }

  static Future<String> exportZipAndShare(BackupBundle bundle) async {
    final dir = await getTemporaryDirectory();
    final stamp = DateTime.now().toIso8601String().split('T').first;
    final path = p.join(dir.path, 'vetpocket-full-backup-$stamp.zip');
    final bytes = await encodeZipBytes(bundle);
    await File(path).writeAsBytes(bytes);

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(path, mimeType: 'application/zip')],
        subject: 'VetPocket Full Media Backup ($stamp)',
        text: 'VetPocket full .zip backup including photos & document vault files ($stamp).',
      ),
    );
    return path;
  }

  static Future<BackupBundle?> pickAndReadBackup() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['json', 'zip'],
    );
    if (files.isEmpty) return null;
    final picked = files.first;
    final path = picked.path;
    if (path == null || path.isEmpty) {
      throw const FormatException('Could not read the selected backup file.');
    }
    if (path.toLowerCase().endsWith('.zip')) {
      final docs = await getApplicationDocumentsDirectory();
      final bytes = await File(path).readAsBytes();
      return decodeZipBytes(zipBytes: bytes, targetDocsDir: docs.path);
    }
    final raw = await File(path).readAsString();
    return decodeBackupAsync(raw);
  }
}

String _encodeBackupMapIsolate(Map<String, dynamic> map) {
  const encoder = JsonEncoder.withIndent('  ');
  return encoder.convert(map);
}

Map<String, dynamic> _decodeBackupToMapIsolate(String rawJson) {
  final decoded = jsonDecode(rawJson);
  if (decoded is! Map) {
    throw const FormatException('Backup file must be a JSON object.');
  }
  final map = Map<String, dynamic>.from(decoded);
  if (map['app'] != AppConstants.appName && !map.containsKey('pets')) {
    throw const FormatException('This file does not look like a VetPocket backup.');
  }
  return map;
}
