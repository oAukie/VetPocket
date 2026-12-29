import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/dose_log.dart';
import '../models/medication.dart';
import '../models/pet.dart';
import '../models/vet_visit.dart';

class AppDatabase {
  static const int schemaVersion = 1;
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
        await db.execute('''
          CREATE TABLE pets (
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
          CREATE TABLE medications (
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
          CREATE TABLE dose_logs (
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
          CREATE INDEX idx_dose_logs_date_key ON dose_logs(date_key)
        ''');
        await db.execute('''
          CREATE UNIQUE INDEX idx_dose_logs_unique_slot
          ON dose_logs(medication_id, date_key, scheduled_slot)
        ''');

        await db.execute('''
          CREATE TABLE vet_visits (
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
      },
    );
    return _db!;
  }

  // ---- Pets ----
  Future<List<Pet>> getPets() async {
    final db = await database;
    final rows = await db.query('pets', orderBy: 'created_at ASC');
    return rows.map(Pet.fromMap).toList();
  }

  Future<void> upsertPet(Pet pet) async {
    final db = await database;
    await db.insert(
      'pets',
      pet.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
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
    await db.insert(
      'medications',
      med.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteMedication(String id) async {
    final db = await database;
    await db.delete('medications', where: 'id = ?', whereArgs: [id]);
  }

  // ---- Dose Logs ----
  Future<List<DoseLog>> getDoseLogs({String? dateKey, int limit = 300}) async {
    final db = await database;
    final rows = dateKey != null
        ? await db.query(
            'dose_logs',
            where: 'date_key = ?',
            whereArgs: [dateKey],
            orderBy: 'given_at DESC',
          )
        : await db.query(
            'dose_logs',
            orderBy: 'given_at DESC',
            limit: limit,
          );
    return rows.map(DoseLog.fromMap).toList();
  }

  Future<void> insertDoseLog(DoseLog log) async {
    final db = await database;
    await db.insert(
      'dose_logs',
      log.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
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
    await db.insert(
      'vet_visits',
      visit.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteVetVisit(String id) async {
    final db = await database;
    await db.delete('vet_visits', where: 'id = ?', whereArgs: [id]);
  }

  // ---- Utility ----
  Future<void> clearAllData() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('dose_logs');
      await txn.delete('vet_visits');
      await txn.delete('medications');
      await txn.delete('pets');
    });
  }
}
