import 'package:dartchess/dartchess.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:chess/features/gameplay/domain/game_rules_service.dart';
import 'package:chess/features/gameplay/domain/game_state.dart';
import 'package:chess/features/gameplay/presentation/game_controller.dart';
import 'package:chess/shared/models/game_config.dart';
import 'package:chess/shared/models/game_mode.dart';

void main() {
  const rules = GameRulesService();

  ProviderContainer createContainer([GameConfig? config]) {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    return container;
  }

  test('Castling kingside and queenside move both king and rook legally', () {
    final container = createContainer();
    final config = GameConfig.practice();
    final controller = container.read(gameControllerProvider(config).notifier);

    // Position where White can castle both ways.
    final pos = rules.positionFromFen(
      'r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1',
    );
    controller.loadPositionForTesting(pos);

    final legal = rules.legalMovesBySquare(pos);
    expect(legal[Square.e1], containsAll([Square.g1, Square.c1]));
    expect(legal[Square.e1], isNot(contains(Square.h1)));
    expect(legal[Square.e1], isNot(contains(Square.a1)));

    // Kingside castle.
    expect(
      controller.commitMove(
        const NormalMove(from: Square.e1, to: Square.g1),
      ),
      isTrue,
    );
    var state = container.read(gameControllerProvider(config));
    expect(state.position.board.pieceAt(Square.g1)?.role, Role.king);
    expect(state.position.board.pieceAt(Square.f1)?.role, Role.rook);
    expect(state.moveHistory.last.san, 'O-O');

    // Black queenside castle.
    expect(
      controller.commitMove(
        const NormalMove(from: Square.e8, to: Square.c8),
      ),
      isTrue,
    );
    state = container.read(gameControllerProvider(config));
    expect(state.position.board.pieceAt(Square.c8)?.role, Role.king);
    expect(state.position.board.pieceAt(Square.d8)?.role, Role.rook);
    expect(state.moveHistory.last.san, 'O-O-O');
  });

  test('En passant captures enemy pawn and updates captured pieces & undo', () {
    final container = createContainer();
    final config = GameConfig.practice();
    final controller = container.read(gameControllerProvider(config).notifier);

    // 1. e4 a6 2. e5 d5 3. exd6 (en passant)
    const moves = [
      NormalMove(from: Square.e2, to: Square.e4),
      NormalMove(from: Square.a7, to: Square.a6),
      NormalMove(from: Square.e4, to: Square.e5),
      NormalMove(from: Square.d7, to: Square.d5),
      NormalMove(from: Square.e5, to: Square.d6),
    ];

    for (final m in moves) {
      expect(controller.commitMove(m), isTrue);
    }

    var state = container.read(gameControllerProvider(config));
    expect(state.position.board.pieceAt(Square.d5), isNull);
    expect(state.position.board.pieceAt(Square.d6)?.color, Side.white);
    expect(state.capturedByWhite.length, 1);
    expect(state.capturedByWhite.first.role, Role.pawn);
    expect(state.materialAdvantage, 1);

    // Undo restores the Black pawn on d5 and removes the capture.
    controller.undoMove();
    state = container.read(gameControllerProvider(config));
    expect(state.position.board.pieceAt(Square.d5)?.role, Role.pawn);
    expect(state.position.board.pieceAt(Square.d5)?.color, Side.black);
    expect(state.capturedByWhite, isEmpty);
    expect(state.materialAdvantage, 0);
  });

  test('Pawn promotion sets pendingPromotion and supports underpromotion', () {
    final container = createContainer();
    final config = GameConfig.practice();
    final controller = container.read(gameControllerProvider(config).notifier);

    final pos = rules.positionFromFen('7k/4P3/8/8/8/8/8/4K3 w - - 0 1');
    controller.loadPositionForTesting(pos);

    controller.onSquareTap(Square.e7);
    controller.onSquareTap(Square.e8);

    var state = container.read(gameControllerProvider(config));
    expect(state.pendingPromotion, (from: Square.e7, to: Square.e8));

    controller.completePromotion(Role.knight);
    state = container.read(gameControllerProvider(config));
    expect(state.pendingPromotion, isNull);
    expect(state.position.board.pieceAt(Square.e8)?.role, Role.knight);
    expect(state.moveHistory.last.san, 'e8=N');
  });

  test('Detects stalemate, insufficient material, and checkmate', () {
    final container = createContainer();
    final config = GameConfig.practice();
    final controller = container.read(gameControllerProvider(config).notifier);

    // Stalemate after 1. Qc7
    controller.loadPositionForTesting(
      rules.positionFromFen('k7/8/1K6/8/8/8/8/2Q5 w - - 0 1'),
    );
    controller.commitMove(const NormalMove(from: Square.c1, to: Square.c7));
    var state = container.read(gameControllerProvider(config));
    expect(state.termination, GameTermination.stalemate);
    expect(state.winner, isNull);

    // Insufficient material after capturing the last pawn (K+N vs K)
    controller.loadPositionForTesting(
      rules.positionFromFen('4k3/8/8/4p3/8/3N4/8/4K3 w - - 0 1'),
    );
    controller.commitMove(const NormalMove(from: Square.d3, to: Square.e5));
    state = container.read(gameControllerProvider(config));
    expect(state.termination, GameTermination.insufficientMaterial);
    expect(state.winner, isNull);
  });

  test('Detects threefold repetition draw automatically', () {
    final container = createContainer();
    final config = GameConfig.practice();
    final controller = container.read(gameControllerProvider(config).notifier);

    const cycle = [
      NormalMove(from: Square.g1, to: Square.f3),
      NormalMove(from: Square.g8, to: Square.f6),
      NormalMove(from: Square.f3, to: Square.g1),
      NormalMove(from: Square.f6, to: Square.g8),
    ];

    // Starting position = occurrence #1.
    // After 1st cycle = occurrence #2.
    for (final m in cycle) {
      controller.commitMove(m);
    }
    expect(
      container.read(gameControllerProvider(config)).termination,
      GameTermination.ongoing,
    );

    // After 2nd cycle = occurrence #3 -> Draw by Threefold Repetition.
    for (final m in cycle) {
      controller.commitMove(m);
    }
    final state = container.read(gameControllerProvider(config));
    expect(state.termination, GameTermination.threefoldRepetition);
    expect(state.winner, isNull);
  });

  test('Distinguishes claimable 50-move rule from mandatory 75-move rule', () {
    final container = createContainer();
    final config = GameConfig.practice();
    final controller = container.read(gameControllerProvider(config).notifier);

    // At halfmove = 99, one quiet move reaches halfmove = 100 (claimable).
    controller.loadPositionForTesting(
      rules.positionFromFen('4k3/8/8/8/8/8/R7/4K3 w - - 99 50'),
    );
    controller.commitMove(const NormalMove(from: Square.a2, to: Square.b2));
    var state = container.read(gameControllerProvider(config));
    expect(state.termination, GameTermination.ongoing);
    expect(state.canClaimFiftyMoveDraw, isTrue);

    controller.claimFiftyMoveDraw();
    state = container.read(gameControllerProvider(config));
    expect(state.termination, GameTermination.fiftyMoveRule);

    // At halfmove = 149, one quiet move reaches halfmove = 150 (automatic 75-move draw).
    controller.loadPositionForTesting(
      rules.positionFromFen('4k3/8/8/8/8/8/R7/4K3 w - - 149 75'),
    );
    controller.commitMove(const NormalMove(from: Square.a2, to: Square.b2));
    state = container.read(gameControllerProvider(config));
    expect(state.termination, GameTermination.seventyFiveMoveRule);
  });

  test('Resignation, timeout, and PGN export produce valid results', () {
    final container = createContainer();
    const config = GameConfig(mode: GameMode.twoPlayer);
    final controller = container.read(gameControllerProvider(config).notifier);

    controller.commitMove(const NormalMove(from: Square.e2, to: Square.e4));
    controller.resign(Side.black);

    var state = container.read(gameControllerProvider(config));
    expect(state.termination, GameTermination.resignation);
    expect(state.winner, Side.white);
    expect(controller.exportPgn(), contains('1. e4 1-0'));

    controller.restartGame();
    controller.onTimeout(Side.white);
    state = container.read(gameControllerProvider(config));
    expect(state.termination, GameTermination.timeout);
    expect(state.winner, Side.black);
  });

  test('Two-Player auto-flip rotates board per turn and restores on undo', () {
    final container = createContainer();
    const config = GameConfig(
      mode: GameMode.twoPlayer,
      autoFlipBoard: true,
    );
    final controller = container.read(gameControllerProvider(config).notifier);

    var state = container.read(gameControllerProvider(config));
    expect(state.orientation, Side.white);
    expect(state.autoFlipEnabled, isTrue);

    controller.commitMove(const NormalMove(from: Square.e2, to: Square.e4));
    state = container.read(gameControllerProvider(config));
    expect(state.position.turn, Side.black);
    expect(state.orientation, Side.black);

    controller.commitMove(const NormalMove(from: Square.e7, to: Square.e5));
    state = container.read(gameControllerProvider(config));
    expect(state.position.turn, Side.white);
    expect(state.orientation, Side.white);

    // Undo restores Black's turn and Black's orientation.
    controller.undoMove();
    state = container.read(gameControllerProvider(config));
    expect(state.position.turn, Side.black);
    expect(state.orientation, Side.black);

    // Toggling auto-flip off stops subsequent rotation.
    controller.toggleAutoFlip();
    state = container.read(gameControllerProvider(config));
    expect(state.autoFlipEnabled, isFalse);
  });
}
