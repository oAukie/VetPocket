import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/care_log.dart';
import '../models/dose_log.dart';
import '../models/expense_entry.dart';
import '../models/feeding_goal.dart';
import '../models/feeding_log.dart';
import '../models/food_supply.dart';
import '../models/medication.dart';
import '../models/pet.dart';
import '../models/pet_document.dart';
import '../models/symptom_log.dart';
import '../models/vaccination.dart';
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

  const BackupBundle({
    this.formatVersion = 4,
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
      documents.length;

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

  static Future<String> exportAndShare(BackupBundle bundle) async {
    final dir = await getTemporaryDirectory();
    final stamp = DateTime.now().toIso8601String().split('T').first;
    final path = p.join(dir.path, 'vetpocket-backup-$stamp.json');
    final file = File(path);
    await file.writeAsString(encodeBackup(bundle));

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(path, mimeType: 'application/json')],
        subject: 'VetPocket Backup ($stamp)',
        text: 'VetPocket offline backup exported on $stamp '
            '(${bundle.pets.length} pets, ${bundle.medications.length} meds, '
            '${bundle.feedingLogs.length} feedings, ${bundle.careLogs.length} care logs).',
      ),
    );
    return path;
  }

  static Future<BackupBundle?> pickAndReadBackup() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['json'],
    );
    if (files.isEmpty) return null;
    final picked = files.first;
    final path = picked.path;
    if (path == null || path.isEmpty) {
      throw const FormatException('Could not read the selected backup file.');
    }
    final raw = await File(path).readAsString();
    return decodeBackup(raw);
  }
}
