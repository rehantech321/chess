import 'package:dartchess/dartchess.dart';

import '../../../shared/models/game_config.dart';
import '../../../shared/models/game_mode.dart';
import 'game_state.dart';

/// Single source of truth for chess rules and move validation, backed by [dartchess].
class GameRulesService {
  const GameRulesService();

  /// Creates the standard starting chess position.
  Position createInitialPosition() => Chess.initial;

  /// Creates a position from a FEN string for testing or game review.
  Position positionFromFen(String fen) {
    return Chess.fromSetup(Setup.parseFen(fen));
  }

  /// Returns all legal destination squares mapped by origin square,
  /// normalizing castling destinations to standard king targets (`g1`/`c1`/`g8`/`c8`).
  Map<Square, Set<Square>> legalMovesBySquare(Position position) {
    final raw = position.legalMoves;
    final kingSquare = position.board.kingOf(position.turn);
    final result = <Square, Set<Square>>{};

    for (final entry in raw.entries) {
      final dests = entry.value.squares;
      if (dests.isEmpty) continue;

      final from = entry.key;
      final normalized = <Square>{};
      for (final target in dests) {
        if (kingSquare != null && from == kingSquare && from.file == File.e) {
          if (target == Square.h1) {
            normalized.add(Square.g1);
            continue;
          }
          if (target == Square.a1) {
            normalized.add(Square.c1);
            continue;
          }
          if (target == Square.h8) {
            normalized.add(Square.g8);
            continue;
          }
          if (target == Square.a8) {
            normalized.add(Square.c8);
            continue;
          }
        }
        normalized.add(target);
      }
      result[from] = normalized;
    }

    return result;
  }

  /// Validates [move] against [position] and returns the next position and SAN.
  ///
  /// Throws [PlayException] if the move is illegal.
  (Position nextPosition, String san) applyMove(
    Position position,
    NormalMove move,
  ) {
    return position.makeSan(move);
  }

  /// Returns the piece captured by [move] on [before], including en passant.
  Piece? detectCapturedPiece(Position before, NormalMove move) {
    final movingPiece = before.board.pieceAt(move.from);
    if (movingPiece == null) return null;

    if (movingPiece.role == Role.pawn && move.to == before.epSquare) {
      return Piece(color: before.turn.opposite, role: Role.pawn);
    }

    final targetPiece = before.board.pieceAt(move.to);
    if (targetPiece != null && targetPiece.color != before.turn) {
      return targetPiece;
    }
    return null;
  }

  /// Returns whether a move from [from] to [to] requires pawn promotion.
  bool isPromotionMove(Position position, Square from, Square to) {
    final piece = position.board.pieceAt(from);
    if (piece == null || piece.role != Role.pawn) {
      return false;
    }
    final isBackrank =
        (piece.color == Side.white && to.rank == Rank.eighth) ||
        (piece.color == Side.black && to.rank == Rank.first);
    if (!isBackrank) {
      return false;
    }
    return position.isLegal(
      NormalMove(from: from, to: to, promotion: Role.queen),
    );
  }

  /// Position identity used for FIDE threefold repetition (placement, turn,
  /// castling rights, and legal en passant square).
  String repetitionKey(Position position) {
    final parts = position.fen.split(' ');
    return parts.take(4).join(' ');
  }

  /// Returns true when the latest position in [history] has occurred at least 3 times.
  bool isThreefoldRepetition(List<Position> history) {
    if (history.length < 5) return false;
    final latestKey = repetitionKey(history.last);
    var count = 0;
    for (final pos in history) {
      if (repetitionKey(pos) == latestKey) {
        count++;
        if (count >= 3) return true;
      }
    }
    return false;
  }

  /// Returns true when the 50-move draw claim threshold (100 half-moves) is met.
  bool canClaimFiftyMoveDraw(Position position) => position.halfmoves >= 100;

  /// Returns true when the mandatory 75-move draw threshold (150 half-moves) is met.
  bool isSeventyFiveMoveDraw(Position position) => position.halfmoves >= 150;

  /// Evaluates automatic game-ending conditions after a move has been played.
  (GameTermination termination, Side? winner) evaluateTermination(
    Position nextPosition,
    List<Position> nextHistory,
  ) {
    if (nextPosition.isCheckmate) {
      return (GameTermination.checkmate, nextPosition.turn.opposite);
    }
    if (nextPosition.isStalemate) {
      return (GameTermination.stalemate, null);
    }
    if (nextPosition.isInsufficientMaterial) {
      return (GameTermination.insufficientMaterial, null);
    }
    if (isSeventyFiveMoveDraw(nextPosition)) {
      return (GameTermination.seventyFiveMoveRule, null);
    }
    if (isThreefoldRepetition(nextHistory)) {
      return (GameTermination.threefoldRepetition, null);
    }
    return (GameTermination.ongoing, null);
  }

  /// Builds a standard PGN representation of the game.
  String buildPgn({
    required GameConfig config,
    required List<MoveHistoryEntry> moves,
    required GameTermination termination,
    required Side? winner,
    DateTime? date,
  }) {
    final playedDate = date ?? DateTime.now();
    final dateHeader =
        '${playedDate.year.toString().padLeft(4, '0')}.'
        '${playedDate.month.toString().padLeft(2, '0')}.'
        '${playedDate.day.toString().padLeft(2, '0')}';

    final resultToken = switch (termination) {
      GameTermination.ongoing => '*',
      GameTermination.checkmate ||
      GameTermination.resignation ||
      GameTermination.timeout =>
        winner == Side.white ? '1-0' : '0-1',
      GameTermination.stalemate ||
      GameTermination.insufficientMaterial ||
      GameTermination.threefoldRepetition ||
      GameTermination.fiftyMoveRule ||
      GameTermination.seventyFiveMoveRule =>
        '1/2-1/2',
    };

    final whiteName = switch (config.mode) {
      GameMode.vsComputer =>
        config.playerSide == Side.white
            ? 'Player'
            : 'Stockfish (${config.difficulty.label})',
      GameMode.twoPlayer => 'Player 1',
      GameMode.practice => 'White',
    };

    final blackName = switch (config.mode) {
      GameMode.vsComputer =>
        config.playerSide == Side.black
            ? 'Player'
            : 'Stockfish (${config.difficulty.label})',
      GameMode.twoPlayer => 'Player 2',
      GameMode.practice => 'Black',
    };

    final buffer = StringBuffer()
      ..writeln('[Event "${config.mode.label}"]')
      ..writeln('[Site "Offline Mobile"]')
      ..writeln('[Date "$dateHeader"]')
      ..writeln('[White "$whiteName"]')
      ..writeln('[Black "$blackName"]')
      ..writeln('[Result "$resultToken"]')
      ..writeln();

    for (var i = 0; i < moves.length; i++) {
      if (i.isEven) {
        buffer.write('${(i ~/ 2) + 1}. ${moves[i].san} ');
      } else {
        buffer.write('${moves[i].san} ');
      }
    }
    buffer.write(resultToken);
    return buffer.toString().trim();
  }
}
