import 'package:dartchess/dartchess.dart';

/// Small exhaustive solver for short forced checkmates.
///
/// Puzzles accept every winning move, not just one stored answer, so a player
/// who finds a different mate is still marked correct.
abstract final class MateSolver {
  /// All legal moves in [position] (pawn promotions to queen and knight).
  static List<NormalMove> legalMoves(Position position) {
    final moves = <NormalMove>[];
    for (final entry in position.legalMoves.entries) {
      final from = entry.key;
      final piece = position.board.pieceAt(from);
      for (final to in entry.value.squares) {
        final promotes =
            piece?.role == Role.pawn && (to.rank == Rank.first || to.rank == Rank.eighth);
        if (promotes) {
          moves.add(NormalMove(from: from, to: to, promotion: Role.queen));
          moves.add(NormalMove(from: from, to: to, promotion: Role.knight));
        } else {
          moves.add(NormalMove(from: from, to: to));
        }
      }
    }
    return moves;
  }

  /// Whether the side to move in [position] can force mate within [moves]
  /// of its own moves.
  static bool canForceMate(Position position, int moves) {
    for (final move in legalMoves(position)) {
      if (isWinningMove(position, move, moves)) return true;
    }
    return false;
  }

  /// Whether playing [move] keeps a forced mate within [moves] moves
  /// (counting this one).
  static bool isWinningMove(Position position, NormalMove move, int moves) {
    if (!position.isLegal(move)) return false;
    final after = position.play(move);
    if (after.isCheckmate) return true;
    if (moves <= 1 || after.isStalemate || after.isInsufficientMaterial) {
      return false;
    }
    final replies = legalMoves(after);
    if (replies.isEmpty) return false;
    for (final reply in replies) {
      if (!canForceMate(after.play(reply), moves - 1)) return false;
    }
    return true;
  }

  /// A move for the side to move that mates within [moves], if one exists.
  static NormalMove? findWinningMove(Position position, int moves) {
    for (final move in legalMoves(position)) {
      if (isWinningMove(position, move, moves)) return move;
    }
    return null;
  }

  /// The defender's most stubborn reply: one that does not allow an
  /// immediate mate if possible, otherwise any legal reply.
  static NormalMove? bestDefence(Position position, int movesLeftForAttacker) {
    final replies = legalMoves(position);
    if (replies.isEmpty) return null;
    for (final reply in replies) {
      if (!canForceMate(position.play(reply), movesLeftForAttacker - 1)) {
        return reply;
      }
    }
    return replies.first;
  }
}
