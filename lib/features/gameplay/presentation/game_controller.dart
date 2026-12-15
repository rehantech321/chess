import 'dart:async';

import 'package:dartchess/dartchess.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/models/game_config.dart';
import '../../../shared/models/game_mode.dart';
import '../../../shared/providers/core_providers.dart';
import '../../chess_engine/domain/ai_think_time.dart';
import '../domain/game_rules_service.dart';
import '../domain/game_state.dart';

/// Manages complete chess gameplay state, rules validation, promotion,
/// draw claims, resignation, timeout, board orientation, and Stockfish AI turns.
class GameController extends Notifier<GameState> {
  GameController(this.config);

  final GameConfig config;
  static const GameRulesService _rules = GameRulesService();
  int _searchEpoch = 0;

  /// When set (by the game screen), the computer takes human-like time over
  /// its moves; this reads the computer's remaining clock time.
  Duration? Function()? aiClockRemaining;
  bool humanLikeThinking = false;
  final AiThinkTime _thinkTime = AiThinkTime();

  Duration _plannedThinkTime() {
    final history = state.moveHistory;
    final lastMove = history.isEmpty ? null : history.last;
    return _thinkTime.plan(
      timeControl: config.timeControl,
      remaining: aiClockRemaining?.call(),
      difficulty: config.difficulty,
      aiMoveNumber: history.length ~/ 2 + 1,
      legalMoveCount: state.position.legalMoves.values.fold(
        0,
        (sum, dests) => sum + dests.size,
      ),
      replyToForcing:
          lastMove != null &&
          (lastMove.isCheck || lastMove.capturedPiece != null),
    );
  }

  @override
  GameState build() {
    final engine = ref.read(chessEngineServiceProvider);
    ref.onDispose(() {
      _searchEpoch++;
      unawaited(engine.stop());
    });

    final initial = _rules.createInitialPosition();
    final initialState = GameState(
      config: config,
      position: initial,
      positionHistory: [initial],
      moveHistory: const [],
      orientation: config.playerSide,
      autoFlipEnabled:
          config.mode == GameMode.twoPlayer && config.autoFlipBoard,
    );

    if (config.mode == GameMode.vsComputer && config.playerSide == Side.black) {
      Future.microtask(_triggerAiMoveIfNeeded);
    }

    return initialState;
  }

  /// Handles tapping any square on the board.
  void onSquareTap(Square square) {
    if (state.isGameOver ||
        state.pendingPromotion != null ||
        state.isComputerTurn ||
        state.isAiThinking) {
      return;
    }

    final selected = state.selectedSquare;
    if (selected != null && state.legalDestinations.contains(square)) {
      _attemptMove(selected, square, animate: true);
      return;
    }

    final piece = state.position.board.pieceAt(square);
    if (piece != null && piece.color == state.position.turn) {
      if (selected == square) {
        state = state.copyWith(
          selectedSquare: null,
          legalDestinations: const {},
        );
        return;
      }
      final legalMap = _rules.legalMovesBySquare(state.position);
      state = state.copyWith(
        selectedSquare: square,
        legalDestinations: legalMap[square] ?? const {},
      );
      return;
    }

    if (selected != null) {
      state = state.copyWith(selectedSquare: null, legalDestinations: const {});
    }
  }

  /// Handles dragging and dropping a piece from [from] to [to].
  void onPieceDrop(Square from, Square to) {
    if (state.isGameOver ||
        state.pendingPromotion != null ||
        state.isComputerTurn ||
        state.isAiThinking) {
      return;
    }
    final legalMap = _rules.legalMovesBySquare(state.position);
    final dests = legalMap[from] ?? const {};
    if (!dests.contains(to)) {
      state = state.copyWith(selectedSquare: null, legalDestinations: const {});
      return;
    }
    _attemptMove(from, to, animate: false);
  }

  void _attemptMove(Square from, Square to, {required bool animate}) {
    if (_rules.isPromotionMove(state.position, from, to)) {
      state = state.copyWith(
        selectedSquare: null,
        legalDestinations: const {},
        pendingPromotion: (from: from, to: to),
        animateLastMove: animate,
      );
      return;
    }
    commitMove(
      NormalMove(from: from, to: to),
      animate: animate,
    );
  }

  /// Completes a pending pawn promotion with the player's chosen [role].
  void completePromotion(Role role) {
    final pending = state.pendingPromotion;
    if (pending == null || state.isGameOver) return;
    final move = NormalMove(
      from: pending.from,
      to: pending.to,
      promotion: role,
    );
    commitMove(move, animate: state.animateLastMove);
  }

  /// Cancels the pending promotion prompt without applying a move.
  void cancelPromotion() {
    if (state.pendingPromotion == null) return;
    state = state.copyWith(pendingPromotion: null);
  }

  /// Validates and applies [move] through [GameRulesService] (`dartchess`).
  bool commitMove(NormalMove move, {bool animate = true}) {
    if (state.isGameOver) return false;
    final currentPos = state.position;
    if (!currentPos.isLegal(move)) {
      state = state.copyWith(
        selectedSquare: null,
        legalDestinations: const {},
        pendingPromotion: null,
        isAiThinking: false,
      );
      return false;
    }

    final captured = _rules.detectCapturedPiece(currentPos, move);
    final (nextPos, san) = _rules.applyMove(currentPos, move);
    final nextHistory = [...state.positionHistory, nextPos];
    final (termination, winner) = _rules.evaluateTermination(
      nextPos,
      nextHistory,
    );

    final entry = MoveHistoryEntry(
      move: move,
      san: san,
      playedBy: currentPos.turn,
      fenAfter: nextPos.fen,
      capturedPiece: captured,
      isCheck: nextPos.isCheck,
      isCheckmate: nextPos.isCheckmate,
    );

    final nextOrientation =
        config.mode == GameMode.twoPlayer &&
            state.autoFlipEnabled &&
            termination == GameTermination.ongoing
        ? nextPos.turn
        : state.orientation;

    state = state.copyWith(
      position: nextPos,
      positionHistory: nextHistory,
      moveHistory: [...state.moveHistory, entry],
      orientation: nextOrientation,
      selectedSquare: null,
      legalDestinations: const {},
      pendingPromotion: null,
      termination: termination,
      winner: winner,
      canClaimFiftyMoveDraw:
          termination == GameTermination.ongoing &&
          _rules.canClaimFiftyMoveDraw(nextPos),
      animateLastMove: animate,
      isAiThinking: false,
      aiErrorMessage: null,
    );

    if (state.isComputerTurn) {
      unawaited(_triggerAiMoveIfNeeded());
    }
    return true;
  }

  Future<void> _triggerAiMoveIfNeeded() async {
    if (!ref.mounted ||
        !state.isComputerTurn ||
        state.isAiThinking ||
        state.isGameOver) {
      return;
    }

    final epoch = ++_searchEpoch;
    final fen = state.position.fen;

    state = state.copyWith(isAiThinking: true, aiErrorMessage: null);

    try {
      final engine = ref.read(chessEngineServiceProvider);
      final thinkFor = humanLikeThinking ? _plannedThinkTime() : Duration.zero;
      final watch = Stopwatch()..start();
      final bestUci = await engine.getBestMove(
        fen: fen,
        difficulty: config.difficulty,
      );
      final wait = thinkFor - watch.elapsed;
      if (wait > Duration.zero) await Future<void>.delayed(wait);

      if (!ref.mounted || epoch != _searchEpoch || state.isGameOver) {
        return;
      }

      if (bestUci == null) {
        state = state.copyWith(
          isAiThinking: false,
          aiErrorMessage: 'Engine did not return a move. Tap Retry.',
        );
        return;
      }

      final aiMove = NormalMove.fromUci(bestUci);
      if (!state.position.isLegal(aiMove)) {
        state = state.copyWith(
          isAiThinking: false,
          aiErrorMessage: 'Engine returned an invalid move. Tap Retry.',
        );
        return;
      }

      commitMove(aiMove, animate: true);
    } catch (_) {
      if (!ref.mounted || epoch != _searchEpoch || state.isGameOver) {
        return;
      }
      state = state.copyWith(
        isAiThinking: false,
        aiErrorMessage: 'Stockfish engine is unavailable on this device.',
      );
    }
  }

  /// Retries AI move calculation if an engine error occurred.
  void retryAiMove() {
    if (state.isComputerTurn && !state.isAiThinking) {
      unawaited(_triggerAiMoveIfNeeded());
    }
  }

  /// Cancels any active AI search (for example on app pause).
  void stopAiSearch() {
    if (!state.isAiThinking) return;
    _searchEpoch++;
    unawaited(ref.read(chessEngineServiceProvider).stop());
    state = state.copyWith(isAiThinking: false);
  }

  /// Loads a custom legal FEN position (used for tests and review setups).
  void loadPositionForTesting(Position position) {
    _cancelActiveSearch();
    state = GameState(
      config: config,
      position: position,
      positionHistory: [position],
      moveHistory: const [],
      orientation: state.orientation,
      canClaimFiftyMoveDraw: _rules.canClaimFiftyMoveDraw(position),
    );
  }

  /// Undoes the last half-move (or 2 half-moves in Player vs Computer mode).
  void undoMove({int? steps}) {
    if (state.moveHistory.isEmpty) return;

    final wasComputerTurnOrThinking =
        config.mode == GameMode.vsComputer &&
        (state.isAiThinking || state.isComputerTurn);

    _cancelActiveSearch();

    final defaultSteps = config.mode == GameMode.vsComputer
        ? (wasComputerTurnOrThinking
              ? 1
              : (state.moveHistory.length >= 2 ? 2 : 1))
        : 1;

    final removeCount = (steps ?? defaultSteps).clamp(
      1,
      state.moveHistory.length,
    );
    final nextMoves = state.moveHistory.sublist(
      0,
      state.moveHistory.length - removeCount,
    );
    final nextPositions = state.positionHistory.sublist(
      0,
      state.positionHistory.length - removeCount,
    );
    final nextPos = nextPositions.last;

    final nextOrientation =
        config.mode == GameMode.twoPlayer && state.autoFlipEnabled
        ? nextPos.turn
        : state.orientation;

    state = state.copyWith(
      position: nextPos,
      positionHistory: nextPositions,
      moveHistory: nextMoves,
      orientation: nextOrientation,
      selectedSquare: null,
      legalDestinations: const {},
      pendingPromotion: null,
      termination: GameTermination.ongoing,
      winner: null,
      canClaimFiftyMoveDraw: _rules.canClaimFiftyMoveDraw(nextPos),
      animateLastMove: false,
      isAiThinking: false,
      aiErrorMessage: null,
    );

    if (state.isComputerTurn) {
      unawaited(_triggerAiMoveIfNeeded());
    }
  }

  /// Toggles automatic board rotation after each move in Two-Player mode.
  void toggleAutoFlip() {
    if (config.mode != GameMode.twoPlayer) return;
    final nextAutoFlip = !state.autoFlipEnabled;
    state = state.copyWith(
      autoFlipEnabled: nextAutoFlip,
      orientation: nextAutoFlip && !state.isGameOver
          ? state.position.turn
          : state.orientation,
    );
  }

  /// Claims a draw when the 50-move rule threshold is reached.
  void claimFiftyMoveDraw() {
    if (state.isGameOver || !state.canClaimFiftyMoveDraw) return;
    _cancelActiveSearch();
    state = state.copyWith(
      termination: GameTermination.fiftyMoveRule,
      winner: null,
      canClaimFiftyMoveDraw: false,
      selectedSquare: null,
      legalDestinations: const {},
      isAiThinking: false,
    );
  }

  /// Resigns the match on behalf of [resigningSide] (or human player vs AI).
  void resign([Side? resigningSide]) {
    if (state.isGameOver) return;
    _cancelActiveSearch();
    final loser =
        resigningSide ??
        (config.mode == GameMode.vsComputer
            ? config.playerSide
            : state.position.turn);
    state = state.copyWith(
      termination: GameTermination.resignation,
      winner: loser.opposite,
      selectedSquare: null,
      legalDestinations: const {},
      pendingPromotion: null,
      canClaimFiftyMoveDraw: false,
      isAiThinking: false,
      aiErrorMessage: null,
    );
  }

  /// Marks the game ended due to [timedOutSide] running out of time.
  void onTimeout(Side timedOutSide) {
    if (state.isGameOver) return;
    _cancelActiveSearch();
    state = state.copyWith(
      termination: GameTermination.timeout,
      winner: timedOutSide.opposite,
      selectedSquare: null,
      legalDestinations: const {},
      pendingPromotion: null,
      canClaimFiftyMoveDraw: false,
      isAiThinking: false,
      aiErrorMessage: null,
    );
  }

  /// Flips the visual board orientation.
  void flipBoard() {
    state = state.copyWith(orientation: state.orientation.opposite);
  }

  /// Resets the match back to the standard initial chess position.
  void restartGame() {
    _cancelActiveSearch();
    final initial = _rules.createInitialPosition();
    state = GameState(
      config: config,
      position: initial,
      positionHistory: [initial],
      moveHistory: const [],
      orientation: config.playerSide,
      animateLastMove: false,
      autoFlipEnabled: state.autoFlipEnabled,
    );
    if (state.isComputerTurn) {
      unawaited(_triggerAiMoveIfNeeded());
    }
  }

  /// Exports the current game in standard PGN format.
  String exportPgn() {
    return _rules.buildPgn(
      config: config,
      moves: state.moveHistory,
      termination: state.termination,
      winner: state.winner,
    );
  }

  void _cancelActiveSearch() {
    _searchEpoch++;
    if (state.isAiThinking) {
      unawaited(ref.read(chessEngineServiceProvider).stop());
    }
  }
}

final gameControllerProvider = NotifierProvider.autoDispose
    .family<GameController, GameState, GameConfig>(GameController.new);
