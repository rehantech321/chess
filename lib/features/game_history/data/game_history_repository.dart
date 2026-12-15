import '../../../core/constants/app_constants.dart';
import '../../../core/services/database_service.dart';
import '../domain/game_record.dart';

/// Reads and writes completed games in the local SQLite database.
class GameHistoryRepository {
  GameHistoryRepository(this._db);

  final DatabaseService _db;

  /// Saves a new game and returns its id.
  Future<int> insert(GameRecord record) async {
    final db = await _db.database;
    return db.insert(AppConstants.gamesTable, record.toMap()..remove('id'));
  }

  /// Replaces the stored game [id] (used when a finished game is resumed via
  /// undo and then ends again, so it is not saved twice).
  Future<void> update(int id, GameRecord record) async {
    final db = await _db.database;
    await db.update(
      AppConstants.gamesTable,
      record.toMap()..remove('id'),
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// All saved games, newest first.
  Future<List<GameRecord>> all() async {
    final db = await _db.database;
    final rows = await db.query(
      AppConstants.gamesTable,
      orderBy: 'played_at DESC, id DESC',
    );
    return rows.map(GameRecord.fromMap).toList();
  }

  Future<void> delete(int id) async {
    final db = await _db.database;
    await db.delete(AppConstants.gamesTable, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> clear() async {
    final db = await _db.database;
    await db.delete(AppConstants.gamesTable);
  }
}
