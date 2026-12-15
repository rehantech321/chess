import 'dart:async';

import 'package:dartchess/dartchess.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:chess/features/chess_engine/data/stockfish_engine_service.dart';
import 'package:chess/features/chess_engine/domain/chess_engine_service.dart';
import 'package:chess/features/gameplay/presentation/game_controller.dart';
import 'package:chess/shared/models/ai_difficulty.dart';
import 'package:chess/shared/models/game_config.dart';
import 'package:chess/shared/models/game_mode.dart';
import 'package:chess/shared/providers/core_providers.dart';

class _ControlledChessEngine implements ChessEngineService {
  Completer<String?>? pendingCompleter;
  String? nextMove;
  int getBestMoveCalls = 0;
  int stopCalls = 0;

  @override
  Future<void> initialize() async {}

  @override
  Future<String?> getBestMove({
    required String fen,
    required AiDifficulty difficulty,
  }) {
    getBestMoveCalls++;
    if (pendingCompleter != null) {
      return pendingCompleter!.future;
    }
    return Future.value(nextMove);
  }

  @override
  Future<void> stop() async {
    stopCalls++;
    final completer = pendingCompleter;
    pendingCompleter = null;
    if (completer != null && !completer.isCompleted) {
      completer.complete(null);
    }
  }

  @override
  Future<void> dispose() async {}
}

void main() {
  test('StockfishEngineService.parseBestMoveLine parses standard UCI lines', () {
    expect(
      StockfishEngineService.parseBestMoveLine('bestmove e2e4 ponder e7e5'),
      'e2e4',
    );
    expect(
      StockfishEngineService.parseBestMoveLine('bestmove e7e8q'),
      'e7e8q',
    );
    expect(
      StockfishEngineService.parseBestMoveLine('bestmove (none)'),
      isNull,
    );
    expect(
      StockfishEngineService.parseBestMoveLine('info depth 10 score cp 25'),
      isNull,
    );
  });

  test('Player vs Computer triggers legal AI reply and 2-ply undo', () async {
    final fakeEngine = _ControlledChessEngine()..nextMove = 'e7e5';
    final container = ProviderContainer(
      overrides: [
        chessEngineServiceProvider.overrideWithValue(fakeEngine),
      ],
    );
    addTearDown(container.dispose);

    const config = GameConfig(
      mode: GameMode.vsComputer,
      playerSide: Side.white,
      difficulty: AiDifficulty.hard,
    );
    final sub = container.listen(gameControllerProvider(config), (_, _) {});
    addTearDown(sub.close);
    final controller = container.read(gameControllerProvider(config).notifier);

    expect(
      controller.commitMove(const NormalMove(from: Square.e2, to: Square.e4)),
      isTrue,
    );

    // Wait for async AI reply microtask/future to settle.
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);

    var state = container.read(gameControllerProvider(config));
    expect(fakeEngine.getBestMoveCalls, 1);
    expect(state.moveHistory.length, 2);
    expect(state.moveHistory.last.san, 'e5');
    expect(state.position.turn, Side.white);
    expect(state.isAiThinking, isFalse);

    // Undo in vsComputer undoes both AI's reply and human's move.
    controller.undoMove();
    state = container.read(gameControllerProvider(config));
    expect(state.moveHistory, isEmpty);
    expect(state.position.turn, Side.white);
  });

  test('Player as Black triggers opening AI move automatically', () async {
    final fakeEngine = _ControlledChessEngine()..nextMove = 'd2d4';
    final container = ProviderContainer(
      overrides: [
        chessEngineServiceProvider.overrideWithValue(fakeEngine),
      ],
    );
    addTearDown(container.dispose);

    const config = GameConfig(
      mode: GameMode.vsComputer,
      playerSide: Side.black,
      difficulty: AiDifficulty.easy,
    );
    final sub = container.listen(gameControllerProvider(config), (_, _) {});
    addTearDown(sub.close);

    container.read(gameControllerProvider(config));
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);

    final state = container.read(gameControllerProvider(config));
    expect(state.moveHistory.length, 1);
    expect(state.moveHistory.first.san, 'd4');
    expect(state.position.turn, Side.black);
  });

  test('Stale AI response after restart is ignored cleanly', () async {
    final completer = Completer<String?>();
    final fakeEngine = _ControlledChessEngine()..pendingCompleter = completer;
    final container = ProviderContainer(
      overrides: [
        chessEngineServiceProvider.overrideWithValue(fakeEngine),
      ],
    );
    addTearDown(container.dispose);

    const config = GameConfig(
      mode: GameMode.vsComputer,
      playerSide: Side.white,
    );
    final controller = container.read(gameControllerProvider(config).notifier);

    controller.commitMove(const NormalMove(from: Square.e2, to: Square.e4));
    expect(
      container.read(gameControllerProvider(config)).isAiThinking,
      isTrue,
    );

    // Restart while AI is still thinking -> cancels search epoch.
    controller.restartGame();
    expect(fakeEngine.stopCalls, greaterThanOrEqualTo(1));

    // Late completion must not alter the restarted position.
    if (!completer.isCompleted) {
      completer.complete('e7e5');
    }
    await Future<void>.delayed(Duration.zero);

    final state = container.read(gameControllerProvider(config));
    expect(state.moveHistory, isEmpty);
    expect(state.isAiThinking, isFalse);
  });

  test('Illegal engine UCI move is rejected safely', () async {
    final fakeEngine = _ControlledChessEngine()..nextMove = 'e7e1';
    final container = ProviderContainer(
      overrides: [
        chessEngineServiceProvider.overrideWithValue(fakeEngine),
      ],
    );
    addTearDown(container.dispose);

    const config = GameConfig(
      mode: GameMode.vsComputer,
      playerSide: Side.white,
    );
    final sub = container.listen(gameControllerProvider(config), (_, _) {});
    addTearDown(sub.close);
    final controller = container.read(gameControllerProvider(config).notifier);
    controller.commitMove(const NormalMove(from: Square.e2, to: Square.e4));

    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);

    final state = container.read(gameControllerProvider(config));
    expect(state.moveHistory.length, 1);
    expect(state.aiErrorMessage, isNotNull);
    expect(state.isAiThinking, isFalse);
  });
}
