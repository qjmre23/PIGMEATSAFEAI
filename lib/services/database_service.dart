import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

import '../models/detection.dart';
import '../models/finding.dart';
import '../models/scan.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  Database? _db;

  Future<Database> get database async {
    _db ??= await _initDB();
    return _db!;
  }

  Future<Database> _initDB() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'meatalyzer.db');
    return openDatabase(
      path,
      version: 3,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE scans (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        original_image_path TEXT NOT NULL,
        processed_image_path TEXT NOT NULL,
        timestamp TEXT NOT NULL,
        notes TEXT,
        verdict TEXT,
        analysis_confidence TEXT,
        summary_verdict TEXT,
        recommended_action TEXT,
        lat REAL,
        lon REAL,
        temp_celsius REAL,
        humidity_percent REAL,
        weather_description TEXT,
        climate_risk TEXT,
        transport_hours REAL,
        transport_cooling INTEGER,
        transport_type TEXT,
        transport_notes TEXT,
        transport_risk TEXT,
        transport_risk_note TEXT,
        supplier_name TEXT,
        supplier_id TEXT,
        supplier_risk TEXT,
        shelf_life_hours REAL,
        shelf_life_label TEXT,
        decision TEXT,
        llm_explanation TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE detections (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        scan_id INTEGER NOT NULL,
        class_index INTEGER NOT NULL,
        class_name TEXT NOT NULL,
        confidence REAL NOT NULL,
        x REAL NOT NULL,
        y REAL NOT NULL,
        width REAL NOT NULL,
        height REAL NOT NULL,
        FOREIGN KEY (scan_id) REFERENCES scans(id) ON DELETE CASCADE
      )
    ''');
    await db.execute('''
      CREATE TABLE findings (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        scan_id INTEGER NOT NULL,
        observation TEXT NOT NULL,
        implication TEXT NOT NULL,
        classification_label TEXT NOT NULL,
        severity TEXT NOT NULL,
        FOREIGN KEY (scan_id) REFERENCES scans(id) ON DELETE CASCADE
      )
    ''');
  }

  Future<void> _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Add analysis columns to scans
      await db.execute('ALTER TABLE scans ADD COLUMN verdict TEXT');
      await db.execute('ALTER TABLE scans ADD COLUMN analysis_confidence TEXT');
      await db.execute('ALTER TABLE scans ADD COLUMN summary_verdict TEXT');
      await db.execute('ALTER TABLE scans ADD COLUMN recommended_action TEXT');
      // Create findings table
      await db.execute('''
        CREATE TABLE findings (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          scan_id INTEGER NOT NULL,
          observation TEXT NOT NULL,
          implication TEXT NOT NULL,
          classification_label TEXT NOT NULL,
          severity TEXT NOT NULL,
          FOREIGN KEY (scan_id) REFERENCES scans(id) ON DELETE CASCADE
        )
      ''');
    }

    if (oldVersion < 3) {
      // Add PigmeatSafeAI columns to scans table (best-effort; only add missing)
      final cols = await db.rawQuery('PRAGMA table_info(scans)');
      final existing = cols.map((c) => c['name'] as String).toSet();

      Future<void> addCol(String name, String type) async {
        if (existing.contains(name)) return;
        await db.execute('ALTER TABLE scans ADD COLUMN $name $type');
      }

      await addCol('lat', 'REAL');
      await addCol('lon', 'REAL');
      await addCol('temp_celsius', 'REAL');
      await addCol('humidity_percent', 'REAL');
      await addCol('weather_description', 'TEXT');
      await addCol('climate_risk', 'TEXT');
      await addCol('transport_hours', 'REAL');
      await addCol('transport_cooling', 'INTEGER');
      await addCol('transport_type', 'TEXT');
      await addCol('transport_notes', 'TEXT');
      await addCol('transport_risk', 'TEXT');
      await addCol('transport_risk_note', 'TEXT');
      await addCol('supplier_name', 'TEXT');
      await addCol('supplier_id', 'TEXT');
      await addCol('supplier_risk', 'TEXT');
      await addCol('shelf_life_hours', 'REAL');
      await addCol('shelf_life_label', 'TEXT');
      await addCol('decision', 'TEXT');
      await addCol('llm_explanation', 'TEXT');
    }
  }

  /// Inserts a scan, its detections, and its findings in a single transaction.
  Future<int> insertScan(Scan scan) async {
    final db = await database;
    return db.transaction((txn) async {
      final scanId = await txn.insert('scans', scan.toDbMap());
      for (final det in scan.detections) {
        await txn.insert('detections', det.toDbMap(scanId));
      }
      for (final finding in scan.findings) {
        await txn.insert('findings', finding.toDbMap(scanId));
      }
      return scanId;
    });
  }

  Future<List<Scan>> getAllScans() async {
    final db = await database;
    final scanRows = await db.query('scans', orderBy: 'timestamp DESC');
    final scans = <Scan>[];
    for (final row in scanRows) {
      final scanId = (row['id'] as num).toInt();
      final detRows = await db.query(
        'detections',
        where: 'scan_id = ?',
        whereArgs: [scanId],
        orderBy: 'confidence DESC',
      );
      final findingRows = await db.query(
        'findings',
        where: 'scan_id = ?',
        whereArgs: [scanId],
      );
      scans.add(
        Scan.fromDbMap(row).copyWith(
          detections: detRows.map(Detection.fromDbMap).toList(),
          findings: findingRows.map(Finding.fromDbMap).toList(),
        ),
      );
    }
    return scans;
  }

  Future<Scan?> getScanById(int id) async {
    final db = await database;
    final scanRows = await db.query('scans', where: 'id = ?', whereArgs: [id]);
    if (scanRows.isEmpty) return null;
    final detRows = await db.query(
      'detections',
      where: 'scan_id = ?',
      whereArgs: [id],
      orderBy: 'confidence DESC',
    );
    final findingRows = await db.query(
      'findings',
      where: 'scan_id = ?',
      whereArgs: [id],
    );
    return Scan.fromDbMap(scanRows.first).copyWith(
      detections: detRows.map(Detection.fromDbMap).toList(),
      findings: findingRows.map(Finding.fromDbMap).toList(),
    );
  }

  Future<void> deleteScan(int id) async {
    final db = await database;
    await db.delete('scans', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> close() async {
    final db = await database;
    await db.close();
    _db = null;
  }
}
