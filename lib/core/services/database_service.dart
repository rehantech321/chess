import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../constants/app_constants.dart';

/// Manages the local SQLite database connection and schema migrations.
class DatabaseService {
  DatabaseService({
    DatabaseFactory? databaseFactoryOverride,
    String? databasePathOverride,
  }) : _databaseFactory = databaseFactoryOverride ?? databaseFactory,
       _databasePathOverride = databasePathOverride;

  final DatabaseFactory _databaseFactory;
  final String? _databasePathOverride;
  Database? _database;

  Future<Database> get database async {
    final existing = _database;
    if (existing != null && existing.isOpen) {
      return existing;
    }

    final dbPath =
        _databasePathOverride ??
        p.join(await _databaseFactory.getDatabasesPath(), AppConstants.databaseName);

    final opened = await _databaseFactory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: AppConstants.databaseVersion,
        onCreate: _onCreate,
      ),
    );
    _database = opened;
    return opened;
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE ${AppConstants.gamesTable} (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        played_at TEXT NOT NULL,
        game_mode TEXT NOT NULL,
        player_color TEXT NOT NULL,
        winner TEXT NOT NULL,
        termination TEXT NOT NULL,
        total_moves INTEGER NOT NULL,
        duration_seconds INTEGER NOT NULL,
        pgn TEXT NOT NULL
      )
    ''');
  }

  Future<void> close() async {
    final db = _database;
    if (db != null && db.isOpen) {
      await db.close();
      _database = null;
    }
  }
}
