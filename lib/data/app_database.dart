import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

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

class AppDatabase {
  static const int schemaVersion = 8;
  static const String dbName = 'vetpocket.db';

  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();

  Database? _db;
  Future<Database>? _openFuture;

  Future<Database> get database async {
    final existing = _db;
    if (existing != null) return existing;
    final inFlight = _openFuture ??= _openDatabase();
    try {
      final db = await inFlight;
      _db = db;
      return db;
    } catch (_) {
      _openFuture = null;
      rethrow;
    }
  }

  Future<Database> _openDatabase() async {
    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, dbName);
    return openDatabase(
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
        await _createV8Tables(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) await _createV2Tables(db);
        if (oldVersion < 3) await _createV3Tables(db);
        if (oldVersion < 4) await _createV4Tables(db);
        if (oldVersion < 5) await _createV5Tables(db);
        if (oldVersion < 6) await _createV6Tables(db);
        if (oldVersion < 7) await _createV7Tables(db);
        if (oldVersion < 8) await _createV8Tables(db);
      },
    );
  }

  static Future<void> _execAddColumn(Database db, String sql) async {
    try {
      await db.execute(sql);
    } on DatabaseException catch (e) {
      if (!e.toString().toLowerCase().contains('duplicate column')) {
        rethrow;
      }
    }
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
    await _execAddColumn(db, 'ALTER TABLE food_supplies ADD COLUMN bag_cost REAL');
    await _execAddColumn(db, 'ALTER TABLE food_supplies ADD COLUMN opened_at TEXT');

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
    await _execAddColumn(
      db,
      "ALTER TABLE pets ADD COLUMN photo_path TEXT NOT NULL DEFAULT ''",
    );
    await _execAddColumn(
      db,
      'ALTER TABLE pets ADD COLUMN notifications_muted INTEGER NOT NULL DEFAULT 0',
    );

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

  static Future<void> _createV8Tables(Database db) async {
    // v0.4.2-beta flexible med schedules & Skip Today support
    for (final sql in [
      "ALTER TABLE medications ADD COLUMN weekdays TEXT NOT NULL DEFAULT ''",
      'ALTER TABLE medications ADD COLUMN interval_days INTEGER NOT NULL DEFAULT 0',
      "ALTER TABLE medications ADD COLUMN taper_note TEXT NOT NULL DEFAULT ''",
      'ALTER TABLE dose_logs ADD COLUMN skipped INTEGER NOT NULL DEFAULT 0',
      "ALTER TABLE dose_logs ADD COLUMN skip_reason TEXT NOT NULL DEFAULT ''",
    ]) {
      await _execAddColumn(db, sql);
    }

    // v0.4.4-beta Vet Clinic & Care Contacts Directory
    await db.execute('''
      CREATE TABLE IF NOT EXISTS vet_contacts (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        category TEXT NOT NULL DEFAULT 'primaryVet',
        phone TEXT NOT NULL DEFAULT '',
        email TEXT NOT NULL DEFAULT '',
        address TEXT NOT NULL DEFAULT '',
        hours TEXT NOT NULL DEFAULT '',
        notes TEXT NOT NULL DEFAULT ''
      )
    ''');

    // v0.4.5-beta Recurring Care Tasks & Pet Milestones
    await db.execute('''
      CREATE TABLE IF NOT EXISTS care_tasks (
        id TEXT PRIMARY KEY,
        pet_id TEXT NOT NULL,
        title TEXT NOT NULL,
        category TEXT NOT NULL DEFAULT 'other',
        interval_days INTEGER NOT NULL DEFAULT 30,
        last_done_at TEXT,
        next_due_at TEXT,
        notes TEXT NOT NULL DEFAULT '',
        FOREIGN KEY (pet_id) REFERENCES pets(id) ON DELETE CASCADE
      )
    ''');

    // v0.4.3-beta One-Tap Routine Bundles ("Morning / Night Care")
    await db.execute('''
      CREATE TABLE IF NOT EXISTS routine_bundles (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        pet_id TEXT NOT NULL,
        time_of_day TEXT NOT NULL DEFAULT 'morning',
        medication_ids TEXT NOT NULL DEFAULT '',
        include_meal INTEGER NOT NULL DEFAULT 1,
        default_food_name TEXT NOT NULL DEFAULT '',
        default_food_amount REAL NOT NULL DEFAULT 1,
        default_food_unit TEXT NOT NULL DEFAULT 'cups',
        include_water INTEGER NOT NULL DEFAULT 1,
        include_care INTEGER NOT NULL DEFAULT 0,
        care_summary TEXT NOT NULL DEFAULT '',
        FOREIGN KEY (pet_id) REFERENCES pets(id) ON DELETE CASCADE
      )
    ''');

    // Performance optimization: SQLite indexes on hot filter/sort columns
    for (final idxSql in [
      'CREATE INDEX IF NOT EXISTS idx_medications_pet_id ON medications(pet_id)',
      'CREATE INDEX IF NOT EXISTS idx_vet_visits_pet_date ON vet_visits(pet_id, date_time)',
      'CREATE INDEX IF NOT EXISTS idx_feeding_logs_pet_fed ON feeding_logs(pet_id, fed_at)',
      'CREATE INDEX IF NOT EXISTS idx_water_logs_pet_logged ON water_logs(pet_id, logged_at)',
      'CREATE INDEX IF NOT EXISTS idx_care_logs_pet_logged ON care_logs(pet_id, logged_at)',
      'CREATE INDEX IF NOT EXISTS idx_pet_documents_pet_id ON pet_documents(pet_id)',
      'CREATE INDEX IF NOT EXISTS idx_care_tasks_pet_id ON care_tasks(pet_id)',
      'CREATE INDEX IF NOT EXISTS idx_routine_bundles_pet_id ON routine_bundles(pet_id)',
    ]) {
      await db.execute(idxSql);
    }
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

  // ---- Vet Contacts (v0.4.4-beta) ----
  Future<List<VetContact>> getVetContacts() async {
    final db = await database;
    final rows = await db.query('vet_contacts', orderBy: 'name ASC');
    return rows.map(VetContact.fromMap).toList();
  }

  Future<void> upsertVetContact(VetContact contact) async {
    final db = await database;
    await db.insert(
      'vet_contacts',
      contact.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteVetContact(String id) async {
    final db = await database;
    await db.delete('vet_contacts', where: 'id = ?', whereArgs: [id]);
  }

  // ---- Care Tasks & Milestones (v0.4.5-beta) ----
  Future<List<CareTask>> getCareTasks() async {
    final db = await database;
    final rows = await db.query('care_tasks', orderBy: 'next_due_at ASC');
    return rows.map(CareTask.fromMap).toList();
  }

  Future<void> upsertCareTask(CareTask task) async {
    final db = await database;
    await db.insert(
      'care_tasks',
      task.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteCareTask(String id) async {
    final db = await database;
    await db.delete('care_tasks', where: 'id = ?', whereArgs: [id]);
  }

  // ---- Routine Bundles (v0.4.3-beta) ----
  Future<List<RoutineBundle>> getRoutineBundles() async {
    final db = await database;
    final rows = await db.query('routine_bundles', orderBy: 'time_of_day ASC, name ASC');
    return rows.map(RoutineBundle.fromMap).toList();
  }

  Future<void> upsertRoutineBundle(RoutineBundle bundle) async {
    final db = await database;
    await db.insert(
      'routine_bundles',
      bundle.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteRoutineBundle(String id) async {
    final db = await database;
    await db.delete('routine_bundles', where: 'id = ?', whereArgs: [id]);
  }

  // ---- Utility ----
  Future<void> clearAllData() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('routine_bundles');
      await txn.delete('care_tasks');
      await txn.delete('vet_contacts');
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

  /// Rebuilds the SQLite database file to reclaim free pages after large deletes.
  Future<void> vacuumDatabase() async {
    final db = await database;
    await db.execute('VACUUM');
  }

  /// Returns the current SQLite database file size in bytes (0 if not created yet).
  Future<int> getDatabaseFileSizeBytes() async {
    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, dbName);
    final file = File(fullPath);
    if (!await file.exists()) return 0;
    return file.length();
  }

  /// Atomically replaces or merges a full set of records in a single SQLite transaction.
  Future<void> restoreRecordsAtomic({
    required bool replaceExisting,
    List<Pet> pets = const [],
    List<Medication> medications = const [],
    List<DoseLog> doseLogs = const [],
    List<VetVisit> vetVisits = const [],
    List<Vaccination> vaccinations = const [],
    List<WeightLog> weightLogs = const [],
    List<SymptomLog> symptomLogs = const [],
    List<VisitPrepItem> visitPrepItems = const [],
    List<ExpenseEntry> expenses = const [],
    List<FoodSupply> foodSupplies = const [],
    List<FeedingGoal> feedingGoals = const [],
    List<FeedingLog> feedingLogs = const [],
    List<WaterLog> waterLogs = const [],
    List<CareLog> careLogs = const [],
    List<PetDocument> documents = const [],
    List<VetContact> vetContacts = const [],
    List<CareTask> careTasks = const [],
    List<RoutineBundle> routineBundles = const [],
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      final batch = txn.batch();
      if (replaceExisting) {
        batch.delete('routine_bundles');
        batch.delete('care_tasks');
        batch.delete('vet_contacts');
        batch.delete('pet_documents');
        batch.delete('visit_prep_items');
        batch.delete('expenses');
        batch.delete('symptom_logs');
        batch.delete('weight_logs');
        batch.delete('vaccinations');
        batch.delete('care_logs');
        batch.delete('feeding_goals');
        batch.delete('feeding_logs');
        batch.delete('water_logs');
        batch.delete('food_supplies');
        batch.delete('dose_logs');
        batch.delete('vet_visits');
        batch.delete('medications');
        batch.delete('pets');
      }
      for (final p in pets) {
        batch.insert('pets', p.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final m in medications) {
        batch.insert('medications', m.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final l in doseLogs) {
        batch.insert('dose_logs', l.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final v in vetVisits) {
        batch.insert('vet_visits', v.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final vac in vaccinations) {
        batch.insert('vaccinations', vac.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final w in weightLogs) {
        batch.insert('weight_logs', w.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final s in symptomLogs) {
        batch.insert('symptom_logs', s.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final item in visitPrepItems) {
        batch.insert('visit_prep_items', item.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final e in expenses) {
        batch.insert('expenses', e.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final fs in foodSupplies) {
        batch.insert('food_supplies', fs.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final g in feedingGoals) {
        batch.insert('feeding_goals', g.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final f in feedingLogs) {
        batch.insert('feeding_logs', f.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final wt in waterLogs) {
        batch.insert('water_logs', wt.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final c in careLogs) {
        batch.insert('care_logs', c.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final d in documents) {
        batch.insert('pet_documents', d.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final ct in vetContacts) {
        batch.insert('vet_contacts', ct.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final t in careTasks) {
        batch.insert('care_tasks', t.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final rb in routineBundles) {
        batch.insert('routine_bundles', rb.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
      }
      await batch.commit(noResult: true);
    });
  }

  /// Atomically updates multiple medications in one transaction (e.g. Travel Time-Zone Shift).
  Future<void> upsertMedicationsBatch(List<Medication> medications) async {
    if (medications.isEmpty) return;
    final db = await database;
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final med in medications) {
        batch.insert(
          'medications',
          med.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
  }

  /// Atomically executes all database writes for a one-tap RoutineBundle.
  Future<void> runRoutineAtomic({
    List<DoseLog> doseLogs = const [],
    List<Medication> updatedMedications = const [],
    FeedingLog? feedingLog,
    WaterLog? waterLog,
    CareLog? careLog,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final log in doseLogs) {
        batch.insert('dose_logs', log.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final med in updatedMedications) {
        batch.insert('medications', med.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
      }
      if (feedingLog != null) {
        batch.insert('feeding_logs', feedingLog.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
      }
      if (waterLog != null) {
        batch.insert('water_logs', waterLog.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
      }
      if (careLog != null) {
        batch.insert('care_logs', careLog.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
      }
      await batch.commit(noResult: true);
    });
  }
}
