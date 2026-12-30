import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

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

class AppDatabase {
  static const int schemaVersion = 7;
  static const String dbName = 'vetpocket.db';

  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, dbName);
    _db = await openDatabase(
      fullPath,
      version: schemaVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await _createV1Tables(db);
        await _createV2Tables(db);
        await _createV3Tables(db);
        await _createV4Tables(db);
        await _createV5Tables(db);
        await _createV6Tables(db);
        await _createV7Tables(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) await _createV2Tables(db);
        if (oldVersion < 3) await _createV3Tables(db);
        if (oldVersion < 4) await _createV4Tables(db);
        if (oldVersion < 5) await _createV5Tables(db);
        if (oldVersion < 6) await _createV6Tables(db);
        if (oldVersion < 7) await _createV7Tables(db);
      },
    );
    return _db!;
  }

  static Future<void> _createV1Tables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS pets (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        species TEXT NOT NULL,
        breed TEXT NOT NULL DEFAULT '',
        birth_date TEXT,
        weight_kg REAL,
        microchip_id TEXT NOT NULL DEFAULT '',
        allergies TEXT NOT NULL DEFAULT '',
        do_not_give TEXT NOT NULL DEFAULT '',
        vet_clinic_name TEXT NOT NULL DEFAULT '',
        vet_phone TEXT NOT NULL DEFAULT '',
        emergency_vet_name TEXT NOT NULL DEFAULT '',
        emergency_vet_phone TEXT NOT NULL DEFAULT '',
        notes TEXT NOT NULL DEFAULT '',
        color_value INTEGER NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS medications (
        id TEXT PRIMARY KEY,
        pet_id TEXT NOT NULL,
        name TEXT NOT NULL,
        dosage TEXT NOT NULL,
        frequency TEXT NOT NULL,
        schedule_times TEXT NOT NULL,
        start_date TEXT NOT NULL,
        end_date TEXT,
        remaining_doses REAL,
        refill_threshold REAL,
        prescribed_weight_kg REAL,
        instructions TEXT NOT NULL DEFAULT '',
        status TEXT NOT NULL,
        created_at TEXT NOT NULL,
        FOREIGN KEY (pet_id) REFERENCES pets(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS dose_logs (
        id TEXT PRIMARY KEY,
        medication_id TEXT NOT NULL,
        pet_id TEXT NOT NULL,
        date_key TEXT NOT NULL,
        scheduled_slot TEXT NOT NULL,
        given_at TEXT NOT NULL,
        note TEXT NOT NULL DEFAULT '',
        FOREIGN KEY (medication_id) REFERENCES medications(id) ON DELETE CASCADE,
        FOREIGN KEY (pet_id) REFERENCES pets(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_dose_logs_date_key ON dose_logs(date_key)
    ''');
    await db.execute('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_dose_logs_unique_slot
      ON dose_logs(medication_id, date_key, scheduled_slot)
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS vet_visits (
        id TEXT PRIMARY KEY,
        pet_id TEXT NOT NULL,
        clinic_name TEXT NOT NULL DEFAULT '',
        vet_name TEXT NOT NULL DEFAULT '',
        reason TEXT NOT NULL DEFAULT '',
        date_time TEXT NOT NULL,
        cost REAL,
        notes TEXT NOT NULL DEFAULT '',
        status TEXT NOT NULL,
        created_at TEXT NOT NULL,
        FOREIGN KEY (pet_id) REFERENCES pets(id) ON DELETE CASCADE
      )
    ''');
  }

  static Future<void> _createV2Tables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS vaccinations (
        id TEXT PRIMARY KEY,
        pet_id TEXT NOT NULL,
        name TEXT NOT NULL,
        date_given TEXT NOT NULL,
        next_due_date TEXT,
        clinic_name TEXT NOT NULL DEFAULT '',
        lot_number TEXT NOT NULL DEFAULT '',
        notes TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL,
        FOREIGN KEY (pet_id) REFERENCES pets(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS weight_logs (
        id TEXT PRIMARY KEY,
        pet_id TEXT NOT NULL,
        weight_kg REAL NOT NULL,
        recorded_at TEXT NOT NULL,
        note TEXT NOT NULL DEFAULT '',
        FOREIGN KEY (pet_id) REFERENCES pets(id) ON DELETE CASCADE
      )
    ''');
  }

  static Future<void> _createV3Tables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS symptom_logs (
        id TEXT PRIMARY KEY,
        pet_id TEXT NOT NULL,
        tags TEXT NOT NULL DEFAULT '',
        severity INTEGER NOT NULL DEFAULT 2,
        notes TEXT NOT NULL DEFAULT '',
        photo_path TEXT NOT NULL DEFAULT '',
        recorded_at TEXT NOT NULL,
        FOREIGN KEY (pet_id) REFERENCES pets(id) ON DELETE CASCADE
      )
    ''');
  }

  static Future<void> _createV4Tables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS visit_prep_items (
        id TEXT PRIMARY KEY,
        visit_id TEXT NOT NULL,
        text TEXT NOT NULL,
        source_type TEXT NOT NULL DEFAULT 'question',
        is_checked INTEGER NOT NULL DEFAULT 0,
        vet_answer TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL,
        FOREIGN KEY (visit_id) REFERENCES vet_visits(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS expenses (
        id TEXT PRIMARY KEY,
        pet_id TEXT NOT NULL,
        category TEXT NOT NULL,
        title TEXT NOT NULL,
        amount REAL NOT NULL,
        date TEXT NOT NULL,
        notes TEXT NOT NULL DEFAULT '',
        FOREIGN KEY (pet_id) REFERENCES pets(id) ON DELETE CASCADE
      )
    ''');
  }

  static Future<void> _createV5Tables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS food_supplies (
        id TEXT PRIMARY KEY,
        pet_id TEXT NOT NULL DEFAULT '',
        name TEXT NOT NULL,
        remaining_amount REAL NOT NULL DEFAULT 0,
        total_amount REAL NOT NULL DEFAULT 0,
        unit TEXT NOT NULL DEFAULT 'cups',
        low_threshold REAL NOT NULL DEFAULT 4,
        last_refilled_at TEXT,
        notes TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS feeding_logs (
        id TEXT PRIMARY KEY,
        pet_id TEXT NOT NULL,
        meal_type TEXT NOT NULL DEFAULT 'other',
        food_name TEXT NOT NULL DEFAULT '',
        amount REAL NOT NULL DEFAULT 1,
        unit TEXT NOT NULL DEFAULT 'cups',
        appetite TEXT NOT NULL DEFAULT 'ateAll',
        supply_id TEXT NOT NULL DEFAULT '',
        fed_at TEXT NOT NULL,
        notes TEXT NOT NULL DEFAULT '',
        FOREIGN KEY (pet_id) REFERENCES pets(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS water_logs (
        id TEXT PRIMARY KEY,
        pet_id TEXT NOT NULL,
        action TEXT NOT NULL DEFAULT 'Refilled',
        amount_oz REAL,
        bowl_cleaned INTEGER NOT NULL DEFAULT 0,
        logged_at TEXT NOT NULL,
        notes TEXT NOT NULL DEFAULT '',
        FOREIGN KEY (pet_id) REFERENCES pets(id) ON DELETE CASCADE
      )
    ''');
  }

  static Future<void> _createV6Tables(Database db) async {
    // Safely add v0.2.4 cost-per-day columns to existing v5 food_supplies tables.
    try {
      await db.execute('ALTER TABLE food_supplies ADD COLUMN bag_cost REAL');
    } catch (_) {}
    try {
      await db.execute('ALTER TABLE food_supplies ADD COLUMN opened_at TEXT');
    } catch (_) {}

    await db.execute('''
      CREATE TABLE IF NOT EXISTS feeding_goals (
        pet_id TEXT PRIMARY KEY,
        daily_food_amount REAL NOT NULL DEFAULT 0,
        daily_food_unit TEXT NOT NULL DEFAULT 'cups',
        daily_water_refills INTEGER NOT NULL DEFAULT 0,
        meal_reminder_times TEXT NOT NULL DEFAULT '',
        FOREIGN KEY (pet_id) REFERENCES pets(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS care_logs (
        id TEXT PRIMARY KEY,
        pet_id TEXT NOT NULL,
        category TEXT NOT NULL DEFAULT 'other',
        summary TEXT NOT NULL DEFAULT '',
        logged_at TEXT NOT NULL,
        notes TEXT NOT NULL DEFAULT '',
        FOREIGN KEY (pet_id) REFERENCES pets(id) ON DELETE CASCADE
      )
    ''');
  }

  static Future<void> _createV7Tables(Database db) async {
    try {
      await db.execute("ALTER TABLE pets ADD COLUMN photo_path TEXT NOT NULL DEFAULT ''");
    } catch (_) {}
    try {
      await db.execute(
          'ALTER TABLE pets ADD COLUMN notifications_muted INTEGER NOT NULL DEFAULT 0');
    } catch (_) {}

    await db.execute('''
      CREATE TABLE IF NOT EXISTS pet_documents (
        id TEXT PRIMARY KEY,
        pet_id TEXT NOT NULL,
        title TEXT NOT NULL,
        category TEXT NOT NULL DEFAULT 'other',
        file_path TEXT NOT NULL,
        file_name TEXT NOT NULL DEFAULT '',
        mime_type TEXT NOT NULL DEFAULT 'application/octet-stream',
        file_size_bytes INTEGER NOT NULL DEFAULT 0,
        notes TEXT NOT NULL DEFAULT '',
        added_at TEXT NOT NULL,
        FOREIGN KEY (pet_id) REFERENCES pets(id) ON DELETE CASCADE
      )
    ''');
  }

  // ---- Pets ----
  Future<List<Pet>> getPets() async {
    final db = await database;
    final rows = await db.query('pets', orderBy: 'created_at ASC');
    return rows.map(Pet.fromMap).toList();
  }

  Future<void> upsertPet(Pet pet) async {
    final db = await database;
    await db.insert('pets', pet.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deletePet(String id) async {
    final db = await database;
    await db.delete('pets', where: 'id = ?', whereArgs: [id]);
  }

  // ---- Medications ----
  Future<List<Medication>> getMedications() async {
    final db = await database;
    final rows = await db.query('medications', orderBy: 'created_at DESC');
    return rows.map(Medication.fromMap).toList();
  }

  Future<void> upsertMedication(Medication med) async {
    final db = await database;
    await db.insert('medications', med.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteMedication(String id) async {
    final db = await database;
    await db.delete('medications', where: 'id = ?', whereArgs: [id]);
  }

  // ---- Dose Logs ----
  Future<List<DoseLog>> getDoseLogs({String? dateKey, int limit = 1000}) async {
    final db = await database;
    final rows = dateKey != null
        ? await db.query(
            'dose_logs',
            where: 'date_key = ?',
            whereArgs: [dateKey],
            orderBy: 'given_at DESC',
          )
        : await db.query('dose_logs', orderBy: 'given_at DESC', limit: limit);
    return rows.map(DoseLog.fromMap).toList();
  }

  Future<void> insertDoseLog(DoseLog log) async {
    final db = await database;
    await db.insert('dose_logs', log.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteDoseLog(String id) async {
    final db = await database;
    await db.delete('dose_logs', where: 'id = ?', whereArgs: [id]);
  }

  // ---- Vet Visits ----
  Future<List<VetVisit>> getVetVisits() async {
    final db = await database;
    final rows = await db.query('vet_visits', orderBy: 'date_time ASC');
    return rows.map(VetVisit.fromMap).toList();
  }

  Future<void> upsertVetVisit(VetVisit visit) async {
    final db = await database;
    await db.insert('vet_visits', visit.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteVetVisit(String id) async {
    final db = await database;
    await db.delete('vet_visits', where: 'id = ?', whereArgs: [id]);
  }

  // ---- Vaccinations (v0.1.2) ----
  Future<List<Vaccination>> getVaccinations() async {
    final db = await database;
    final rows = await db.query('vaccinations', orderBy: 'date_given DESC');
    return rows.map(Vaccination.fromMap).toList();
  }

  Future<void> upsertVaccination(Vaccination vaccine) async {
    final db = await database;
    await db.insert('vaccinations', vaccine.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteVaccination(String id) async {
    final db = await database;
    await db.delete('vaccinations', where: 'id = ?', whereArgs: [id]);
  }

  // ---- Weight Logs (v0.1.2) ----
  Future<List<WeightLog>> getWeightLogs() async {
    final db = await database;
    final rows = await db.query('weight_logs', orderBy: 'recorded_at ASC');
    return rows.map(WeightLog.fromMap).toList();
  }

  Future<void> upsertWeightLog(WeightLog log) async {
    final db = await database;
    await db.insert('weight_logs', log.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteWeightLog(String id) async {
    final db = await database;
    await db.delete('weight_logs', where: 'id = ?', whereArgs: [id]);
  }

  // ---- Symptom Logs (v0.1.3) ----
  Future<List<SymptomLog>> getSymptomLogs() async {
    final db = await database;
    final rows = await db.query('symptom_logs', orderBy: 'recorded_at DESC');
    return rows.map(SymptomLog.fromMap).toList();
  }

  Future<void> upsertSymptomLog(SymptomLog log) async {
    final db = await database;
    await db.insert('symptom_logs', log.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteSymptomLog(String id) async {
    final db = await database;
    await db.delete('symptom_logs', where: 'id = ?', whereArgs: [id]);
  }

  // ---- Visit Prep Items (v0.1.4) ----
  Future<List<VisitPrepItem>> getVisitPrepItems() async {
    final db = await database;
    final rows = await db.query('visit_prep_items', orderBy: 'created_at ASC');
    return rows.map(VisitPrepItem.fromMap).toList();
  }

  Future<void> upsertVisitPrepItem(VisitPrepItem item) async {
    final db = await database;
    await db.insert('visit_prep_items', item.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteVisitPrepItem(String id) async {
    final db = await database;
    await db.delete('visit_prep_items', where: 'id = ?', whereArgs: [id]);
  }

  // ---- Expenses (v0.1.4) ----
  Future<List<ExpenseEntry>> getExpenses() async {
    final db = await database;
    final rows = await db.query('expenses', orderBy: 'date DESC');
    return rows.map(ExpenseEntry.fromMap).toList();
  }

  Future<void> upsertExpense(ExpenseEntry entry) async {
    final db = await database;
    await db.insert('expenses', entry.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteExpense(String id) async {
    final db = await database;
    await db.delete('expenses', where: 'id = ?', whereArgs: [id]);
  }

  // ---- Food Supplies (v0.2.1) ----
  Future<List<FoodSupply>> getFoodSupplies() async {
    final db = await database;
    final rows = await db.query('food_supplies', orderBy: 'created_at ASC');
    return rows.map(FoodSupply.fromMap).toList();
  }

  Future<void> upsertFoodSupply(FoodSupply supply) async {
    final db = await database;
    await db.insert('food_supplies', supply.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteFoodSupply(String id) async {
    final db = await database;
    await db.delete('food_supplies', where: 'id = ?', whereArgs: [id]);
  }

  // ---- Feeding Logs (v0.2.1) ----
  Future<List<FeedingLog>> getFeedingLogs({int limit = 1000}) async {
    final db = await database;
    final rows = await db.query('feeding_logs', orderBy: 'fed_at DESC', limit: limit);
    return rows.map(FeedingLog.fromMap).toList();
  }

  Future<void> upsertFeedingLog(FeedingLog log) async {
    final db = await database;
    await db.insert('feeding_logs', log.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteFeedingLog(String id) async {
    final db = await database;
    await db.delete('feeding_logs', where: 'id = ?', whereArgs: [id]);
  }

  // ---- Water Logs (v0.2.1) ----
  Future<List<WaterLog>> getWaterLogs({int limit = 1000}) async {
    final db = await database;
    final rows = await db.query('water_logs', orderBy: 'logged_at DESC', limit: limit);
    return rows.map(WaterLog.fromMap).toList();
  }

  Future<void> upsertWaterLog(WaterLog log) async {
    final db = await database;
    await db.insert('water_logs', log.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteWaterLog(String id) async {
    final db = await database;
    await db.delete('water_logs', where: 'id = ?', whereArgs: [id]);
  }

  // ---- Feeding Goals (v0.2.2) ----
  Future<List<FeedingGoal>> getFeedingGoals() async {
    final db = await database;
    final rows = await db.query('feeding_goals');
    return rows.map(FeedingGoal.fromMap).toList();
  }

  Future<void> upsertFeedingGoal(FeedingGoal goal) async {
    final db = await database;
    await db.insert('feeding_goals', goal.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // ---- Care Logs (v0.2.5) ----
  Future<List<CareLog>> getCareLogs({int limit = 1000}) async {
    final db = await database;
    final rows = await db.query('care_logs', orderBy: 'logged_at DESC', limit: limit);
    return rows.map(CareLog.fromMap).toList();
  }

  Future<void> upsertCareLog(CareLog log) async {
    final db = await database;
    await db.insert('care_logs', log.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteCareLog(String id) async {
    final db = await database;
    await db.delete('care_logs', where: 'id = ?', whereArgs: [id]);
  }

  // ---- Pet Documents (v0.3.4-beta) ----
  Future<List<PetDocument>> getPetDocuments() async {
    final db = await database;
    final rows = await db.query('pet_documents', orderBy: 'added_at DESC');
    return rows.map(PetDocument.fromMap).toList();
  }

  Future<void> upsertPetDocument(PetDocument doc) async {
    final db = await database;
    await db.insert(
      'pet_documents',
      doc.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deletePetDocument(String id) async {
    final db = await database;
    await db.delete('pet_documents', where: 'id = ?', whereArgs: [id]);
  }

  // ---- Utility ----
  Future<void> clearAllData() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('pet_documents');
      await txn.delete('visit_prep_items');
      await txn.delete('expenses');
      await txn.delete('symptom_logs');
      await txn.delete('weight_logs');
      await txn.delete('vaccinations');
      await txn.delete('care_logs');
      await txn.delete('feeding_goals');
      await txn.delete('feeding_logs');
      await txn.delete('water_logs');
      await txn.delete('food_supplies');
      await txn.delete('dose_logs');
      await txn.delete('vet_visits');
      await txn.delete('medications');
      await txn.delete('pets');
    });
  }
}
