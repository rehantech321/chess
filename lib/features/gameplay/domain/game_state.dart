import 'package:dartchess/dartchess.dart';
import 'package:flutter/foundation.dart';

import '../../../shared/models/game_config.dart';
import '../../../shared/models/game_mode.dart';

/// Standard chess game termination states.
enum GameTermination {
  ongoing,
  checkmate,
  stalemate,
  insufficientMaterial,
  threefoldRepetition,
  fiftyMoveRule,
  seventyFiveMoveRule,
  resignation,
  timeout,
}

/// Immutable record of a single half-move played in the active match.
@immutable
class MoveHistoryEntry {
  const MoveHistoryEntry({
    required this.move,
    required this.san,
    required this.playedBy,
    required this.fenAfter,
    this.capturedPiece,
    this.isCheck = false,
    this.isCheckmate = false,
  });

  final NormalMove move;
  final String san;
  final Side playedBy;
  final String fenAfter;
  final Piece? capturedPiece;
  final bool isCheck;
  final bool isCheckmate;
}

/// Immutable state for an active chess game session.
@immutable
class GameState {
  const GameState({
    required this.config,
    required this.position,
    required this.positionHistory,
    required this.moveHistory,
    required this.orientation,
    this.selectedSquare,
    this.legalDestinations = const {},
    this.pendingPromotion,
    this.termination = GameTermination.ongoing,
    this.winner,
    this.canClaimFiftyMoveDraw = false,
    this.animateLastMove = true,
    this.autoFlipEnabled = false,
    this.isAiThinking = false,
    this.aiErrorMessage,
  });

  final GameConfig config;
  final Position position;
  final List<Position> positionHistory;
  final List<MoveHistoryEntry> moveHistory;
  final Side orientation;
  final Square? selectedSquare;
  final Set<Square> legalDestinations;
  final ({Square from, Square to})? pendingPromotion;
  final GameTermination termination;
  final Side? winner;
  final bool canClaimFiftyMoveDraw;
  final bool animateLastMove;
  final bool autoFlipEnabled;
  final bool isAiThinking;
  final String? aiErrorMessage;

  bool get isGameOver => termination != GameTermination.ongoing;

  bool get isComputerTurn =>
      config.mode == GameMode.vsComputer &&
      !isGameOver &&
      position.turn != config.playerSide;

  bool get canUndo => moveHistory.isNotEmpty;

  NormalMove? get lastMove =>
      moveHistory.isEmpty ? null : moveHistory.last.move;

  /// Pieces captured by White (i.e. Black pieces removed from the board).
  List<Piece> get capturedByWhite => _sortedCaptured(Side.white);

  /// Pieces captured by Black (i.e. White pieces removed from the board).
  List<Piece> get capturedByBlack => _sortedCaptured(Side.black);

  /// Net material score from White's perspective (positive = White ahead).
  int get materialAdvantage {
    var score = 0;
    for (final entry in moveHistory) {
      final captured = entry.capturedPiece;
      if (captured == null) continue;
      final value = _pieceValue(captured.role);
      score += entry.playedBy == Side.white ? value : -value;
    }
    return score;
  }

  String get statusLabel {
    if (isAiThinking && !isGameOver) {
      return 'Stockfish (${config.difficulty.label}) is thinking...';
    }
    final turnName = position.turn == Side.white ? 'White' : 'Black';
    return switch (termination) {
      GameTermination.ongoing =>
        position.isCheck ? '$turnName is in check' : '$turnName to move',
      GameTermination.checkmate =>
        'Checkmate • ${_sideName(winner)} wins',
      GameTermination.stalemate => 'Draw by stalemate',
      GameTermination.insufficientMaterial => 'Draw • Insufficient material',
      GameTermination.threefoldRepetition => 'Draw • Threefold repetition',
      GameTermination.fiftyMoveRule => 'Draw • Fifty-move rule',
      GameTermination.seventyFiveMoveRule => 'Draw • Seventy-five-move rule',
      GameTermination.resignation =>
        '${_sideName(winner)} wins by resignation',
      GameTermination.timeout => '${_sideName(winner)} wins on time',
    };
  }

  List<Piece> _sortedCaptured(Side capturer) {
    final list = <Piece>[
      for (final entry in moveHistory)
        if (entry.playedBy == capturer && entry.capturedPiece != null)
          entry.capturedPiece!,
    ];
    list.sort((a, b) => _pieceOrder(b.role).compareTo(_pieceOrder(a.role)));
    return list;
  }

  static int _pieceValue(Role role) => switch (role) {
    Role.pawn => 1,
    Role.knight => 3,
    Role.bishop => 3,
    Role.rook => 5,
    Role.queen => 9,
    Role.king => 0,
  };

  static int _pieceOrder(Role role) => switch (role) {
    Role.queen => 5,
    Role.rook => 4,
    Role.bishop => 3,
    Role.knight => 2,
    Role.pawn => 1,
    Role.king => 0,
  };

  static String _sideName(Side? side) =>
      side == Side.white ? 'White' : 'Black';

  GameState copyWith({
    Position? position,
    List<Position>? positionHistory,
    List<MoveHistoryEntry>? moveHistory,
    Side? orientation,
    Object? selectedSquare = _sentinel,
    Set<Square>? legalDestinations,
    Object? pendingPromotion = _sentinel,
    GameTermination? termination,
    Object? winner = _sentinel,
    bool? canClaimFiftyMoveDraw,
    bool? animateLastMove,
    bool? autoFlipEnabled,
    bool? isAiThinking,
    Object? aiErrorMessage = _sentinel,
  }) {
    return GameState(
      config: config,
      position: position ?? this.position,
      positionHistory: positionHistory ?? this.positionHistory,
      moveHistory: moveHistory ?? this.moveHistory,
      orientation: orientation ?? this.orientation,
      selectedSquare: selectedSquare == _sentinel
          ? this.selectedSquare
          : selectedSquare as Square?,
      legalDestinations: legalDestinations ?? this.legalDestinations,
      pendingPromotion: pendingPromotion == _sentinel
          ? this.pendingPromotion
          : pendingPromotion as ({Square from, Square to})?,
      termination: termination ?? this.termination,
      winner: winner == _sentinel ? this.winner : winner as Side?,
      canClaimFiftyMoveDraw:
          canClaimFiftyMoveDraw ?? this.canClaimFiftyMoveDraw,
      animateLastMove: animateLastMove ?? this.animateLastMove,
      autoFlipEnabled: autoFlipEnabled ?? this.autoFlipEnabled,
      isAiThinking: isAiThinking ?? this.isAiThinking,
      aiErrorMessage: aiErrorMessage == _sentinel
          ? this.aiErrorMessage
          : aiErrorMessage as String?,
    );
  }
}

const Object _sentinel = Object();
