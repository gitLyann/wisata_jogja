import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/destination.dart';

/// Cache lokal destinasi memakai SQLite/sqflite (Job 10).
///
/// sqflite tidak tersedia di browser, jadi saat aplikasi dijalankan di Chrome
/// (kIsWeb) cache dinonaktifkan: data tetap diambil langsung dari Firestore.
/// Di Android cache tetap berjalan seperti biasa.
class LocalDbService {
  LocalDbService._();
  static final LocalDbService instance = LocalDbService._();

  Database? _db;

  Future<Database> get _database async {
    return _db ??= await _open();
  }

  Future<Database> _open() async {
    final path = join(await getDatabasesPath(), 'wisata_jogja.db');
    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE destinations(
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            category TEXT,
            description TEXT,
            address TEXT,
            latitude REAL,
            longitude REAL,
            ticketPrice INTEGER,
            rating REAL,
            reviewCount INTEGER,
            imageUrl TEXT,
            createdBy TEXT,
            createdAt INTEGER
          )
        ''');
      },
    );
  }

  Future<List<Destination>> getAll() async {
    if (kIsWeb) return const [];
    final db = await _database;
    final rows = await db.query('destinations', orderBy: 'name ASC');
    return rows.map((r) => Destination.fromJson(r)).toList();
  }

  Future<void> replaceAll(List<Destination> items) async {
    if (kIsWeb) return;
    final db = await _database;
    await db.transaction((txn) async {
      await txn.delete('destinations');
      for (final d in items) {
        await txn.insert('destinations', d.toMap(),
            conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }

  Future<void> upsert(Destination d) async {
    if (kIsWeb) return;
    final db = await _database;
    await db.insert('destinations', d.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> delete(String id) async {
    if (kIsWeb) return;
    final db = await _database;
    await db.delete('destinations', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> clear() async {
    if (kIsWeb) return;
    final db = await _database;
    await db.delete('destinations');
  }
}
