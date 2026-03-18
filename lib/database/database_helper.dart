import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/song.dart';
import '../models/fragment.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _db;

  Future<Database> get database async {
    _db ??= await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'music_editor.db');
    return openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE songs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        artist TEXT,
        source_path TEXT,
        source_url TEXT,
        source_type TEXT NOT NULL,
        duration_ms INTEGER,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE fragments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        song_id INTEGER NOT NULL,
        name TEXT NOT NULL,
        start_ms INTEGER NOT NULL,
        end_ms INTEGER NOT NULL,
        export_path TEXT,
        color TEXT,
        created_at TEXT NOT NULL,
        FOREIGN KEY (song_id) REFERENCES songs(id) ON DELETE CASCADE
      )
    ''');
  }

  // ── Songs ─────────────────────────────────────────────────────────────────

  Future<int> insertSong(Song song) async {
    final db = await database;
    return db.insert('songs', song.toMap()..remove('id'));
  }

  Future<List<Song>> getAllSongs() async {
    final db = await database;
    final rows = await db.query('songs', orderBy: 'created_at DESC');
    return rows.map(Song.fromMap).toList();
  }

  Future<Song?> getSongById(int id) async {
    final db = await database;
    final rows = await db.query('songs', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return Song.fromMap(rows.first);
  }

  Future<int> updateSong(Song song) async {
    final db = await database;
    return db.update('songs', song.toMap(), where: 'id = ?', whereArgs: [song.id]);
  }

  Future<int> deleteSong(int id) async {
    final db = await database;
    return db.delete('songs', where: 'id = ?', whereArgs: [id]);
  }

  // ── Fragments ──────────────────────────────────────────────────────────────

  Future<int> insertFragment(Fragment fragment) async {
    final db = await database;
    return db.insert('fragments', fragment.toMap()..remove('id'));
  }

  Future<List<Fragment>> getFragmentsBySong(int songId) async {
    final db = await database;
    final rows = await db.query(
      'fragments',
      where: 'song_id = ?',
      whereArgs: [songId],
      orderBy: 'start_ms ASC',
    );
    return rows.map(Fragment.fromMap).toList();
  }

  Future<List<Fragment>> getAllFragments() async {
    final db = await database;
    final rows = await db.query('fragments', orderBy: 'created_at DESC');
    return rows.map(Fragment.fromMap).toList();
  }

  Future<int> updateFragment(Fragment fragment) async {
    final db = await database;
    return db.update(
      'fragments',
      fragment.toMap(),
      where: 'id = ?',
      whereArgs: [fragment.id],
    );
  }

  Future<int> deleteFragment(int id) async {
    final db = await database;
    return db.delete('fragments', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> getFragmentCount(int songId) async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM fragments WHERE song_id = ?',
      [songId],
    );
    return (result.first['count'] as int?) ?? 0;
  }
}
