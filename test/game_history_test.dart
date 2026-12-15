import 'package:chess/core/services/database_service.dart';
import 'package:chess/features/game_history/data/game_history_repository.dart';
import 'package:chess/features/game_history/domain/game_record.dart';
import 'package:chess/features/game_history/domain/pgn_builder.dart';
import 'package:chess/features/gameplay/domain/game_state.dart';
import 'package:chess/shared/models/game_config.dart';
import 'package:chess/shared/models/game_mode.dart';
import 'package:dartchess/dartchess.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Plays [sans] from the initial position into a finished [GameState].
GameState _playedGame(List<String> sans, {Side? winner, GameTermination? end}) {
  Position pos = Chess.initial;
  final history = <Position>[pos];
  final moves = <MoveHistoryEntry>[];
  for (final san in sans) {
    final move = pos.parseSan(san)! as NormalMove;
    final mover = pos.turn;
    final captured = pos.board.pieceAt(move.to);
    pos = pos.play(move);
    history.add(pos);
    moves.add(
      MoveHistoryEntry(
        move: move,
        san: san,
        playedBy: mover,
        fenAfter: pos.fen,
        capturedPiece: captured,
        isCheck: pos.isCheck,
        isCheckmate: pos.isCheckmate,
      ),
    );
  }
  return GameState(
    config: const GameConfig(mode: GameMode.vsComputer),
    position: pos,
    positionHistory: history,
    moveHistory: moves,
    orientation: Side.white,
    termination: end ?? GameTermination.checkmate,
    winner: winner,
  );
}

void main() {
  // Scholar's mate, including a capture-with-check-mate (Qxf7#).
  const scholars = ['e4', 'e5', 'Bc4', 'Nc6', 'Qh5', 'Nf6', 'Qxf7#'];

  test('PGN round-trips through buildPgn -> replayPgn', () {
    final state = _playedGame(scholars, winner: Side.white);
    final pgn = buildPgn(
      state,
      date: DateTime(2026, 11, 29),
      white: 'You',
      black: 'Stockfish (Medium)',
    );
    expect(pgn, contains('[Result "1-0"]'));
    expect(pgn, contains('[Date "2026.11.29"]'));
    expect(pgn, contains('1. e4 e5 2. Bc4 Nc6 3. Qh5 Nf6 4. Qxf7# 1-0'));

    final replay = replayPgn(pgn);
    expect(replay.sans, scholars);
    expect(replay.positions, hasLength(scholars.length + 1));
    expect(replay.positions.last.isCheckmate, isTrue);
    expect(replay.positions.last.fen, state.position.fen);
  });

  test('draws and castling survive the round trip', () {
    final sans = ['e4', 'e5', 'Nf3', 'Nc6', 'Bc4', 'Bc5', 'O-O', 'Nf6'];
    final state = _playedGame(sans, end: GameTermination.resignation);
    final pgn = buildPgn(state, date: DateTime(2026), white: 'A', black: 'B');
    expect(pgn, contains('[Result "1/2-1/2"]'));
    expect(replayPgn(pgn).sans, sans);
  });

  group('GameHistoryRepository', () {
    late DatabaseService db;
    late GameHistoryRepository repo;

    setUpAll(sqfliteFfiInit);
    setUp(() {
      db = DatabaseService(
        databaseFactoryOverride: databaseFactoryFfi,
        databasePathOverride: inMemoryDatabasePath,
      );
      repo = GameHistoryRepository(db);
    });
    tearDown(() => db.close());

    GameRecord record(DateTime at, String winner) => GameRecord(
      playedAt: at,
      gameMode: GameMode.vsComputer,
      playerColor: 'white',
      winner: winner,
      termination: 'checkmate',
      totalMoves: 7,
      durationSeconds: 95,
      pgn: '1. e4 *',
    );

    test('insert, list newest first, update, delete, clear', () async {
      final a = await repo.insert(record(DateTime(2026, 1, 1), 'white'));
      final b = await repo.insert(record(DateTime(2026, 1, 2), 'black'));

      var all = await repo.all();
      expect(all.map((g) => g.id), [b, a]);
      expect(all.first.resultLabel, 'You lost');
      expect(all.last.resultLabel, 'You won');

      await repo.update(a, record(DateTime(2026, 1, 1), 'draw'));
      all = await repo.all();
      expect(all.firstWhere((g) => g.id == a).resultLabel, 'Draw');
      expect(all, hasLength(2)); // updated in place, not duplicated

      await repo.delete(b);
      expect((await repo.all()).map((g) => g.id), [a]);

      await repo.clear();
      expect(await repo.all(), isEmpty);
    });
  });
}
