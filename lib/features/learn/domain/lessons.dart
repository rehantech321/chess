import 'package:dartchess/dartchess.dart';

/// One "How to Play" topic: a short caption and an animated board demo.
class Lesson {
  const Lesson({
    required this.title,
    required this.caption,
    required this.fen,
    required this.moves,
    this.icon,
  });

  final String title;
  final String caption;

  /// Demo start position.
  final String fen;

  /// Demo moves (UCI). Consecutive moves by the same side are allowed: the
  /// demo hands the turn to whichever side owns the moving piece.
  final List<String> moves;

  /// Piece shown next to the title, if any.
  final Piece? icon;
}

/// A single still of a lesson demo.
class DemoFrame {
  const DemoFrame({
    required this.position,
    this.selected,
    this.destinations = const {},
    this.lastMove,
    this.hold = const Duration(milliseconds: 1100),
  });

  final Position position;
  final Square? selected;
  final Set<Square> destinations;
  final NormalMove? lastMove;
  final Duration hold;
}

/// Expands a [Lesson] into frames: highlight the piece and where it can go,
/// then play the move; finally pause on the result before looping.
List<DemoFrame> buildDemo(Lesson lesson) {
  Position position = Chess.fromSetup(Setup.parseFen(lesson.fen));
  final frames = <DemoFrame>[DemoFrame(position: position)];

  for (final uci in lesson.moves) {
    final move = NormalMove.fromUci(uci);
    final piece = position.board.pieceAt(move.from);
    if (piece == null) throw StateError('${lesson.title}: no piece on ${move.from.name}');
    position = _withTurn(position, piece.color);
    if (!position.isLegal(move)) {
      throw StateError('${lesson.title}: illegal $uci');
    }
    final dests = position.legalMoves[move.from]?.squares.toSet() ?? {};
    // Castling is listed both as "king to g1" and "king onto rook"; only
    // show the two-square king move.
    if (piece.role == Role.king) {
      dests.removeWhere((d) => position.board.pieceAt(d)?.color == piece.color);
    }
    frames.add(
      DemoFrame(position: position, selected: move.from, destinations: dests),
    );
    position = position.play(move);
    frames.add(
      DemoFrame(
        position: position,
        lastMove: move,
        hold: const Duration(milliseconds: 900),
      ),
    );
  }
  // Linger on the final position.
  final last = frames.last;
  frames[frames.length - 1] = DemoFrame(
    position: last.position,
    lastMove: last.lastMove,
    hold: const Duration(milliseconds: 2000),
  );
  return frames;
}

Position _withTurn(Position position, Side side) {
  if (position.turn == side) return position;
  final parts = position.fen.split(' ');
  parts[1] = side == Side.white ? 'w' : 'b';
  parts[3] = '-';
  return Chess.fromSetup(Setup.parseFen(parts.join(' ')));
}

abstract final class Lessons {
  static const List<Lesson> all = [
    Lesson(
      title: 'The Board',
      caption: 'White moves first. Players take turns, one move each.',
      fen: 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1',
      moves: ['e2e4', 'e7e5', 'g1f3', 'b8c6'],
    ),
    Lesson(
      title: 'King',
      caption: 'One square in any direction.',
      fen: 'k7/8/8/8/4K3/8/8/8 w - - 0 1',
      moves: ['e4e5', 'e5f4', 'f4e4'],
      icon: Piece.whiteKing,
    ),
    Lesson(
      title: 'Queen',
      caption: 'Any distance: straight or diagonal.',
      fen: 'k7/8/8/8/3Q4/8/8/7K w - - 0 1',
      moves: ['d4d7', 'd7g4', 'g4c4', 'c4d4'],
      icon: Piece.whiteQueen,
    ),
    Lesson(
      title: 'Rook',
      caption: 'Any distance in a straight line.',
      fen: 'k7/8/8/8/3R4/8/8/7K w - - 0 1',
      moves: ['d4d7', 'd7g7', 'g7g4', 'g4d4'],
      icon: Piece.whiteRook,
    ),
    Lesson(
      title: 'Bishop',
      caption: 'Any distance diagonally.',
      fen: 'k7/8/8/8/3B4/8/8/7K w - - 0 1',
      moves: ['d4g7', 'g7e5', 'e5b2', 'b2d4'],
      icon: Piece.whiteBishop,
    ),
    Lesson(
      title: 'Knight',
      caption: 'Moves in an L shape and jumps over pieces.',
      fen: 'k7/8/8/2PPP3/2PNP3/2PPP3/8/7K w - - 0 1',
      moves: ['d4f5', 'f5d4', 'd4b5', 'b5d4'],
      icon: Piece.whiteKnight,
    ),
    Lesson(
      title: 'Pawn',
      caption: 'Forward one square (two on its first move). Captures diagonally.',
      fen: 'k7/8/8/3p4/8/8/4P3/7K w - - 0 1',
      moves: ['e2e4', 'e4d5', 'd5d6'],
      icon: Piece.whitePawn,
    ),
    Lesson(
      title: 'Check',
      caption: 'The king is attacked. You must move out of check.',
      fen: '4r2k/8/8/8/8/8/8/4K3 w - - 0 1',
      moves: ['e1d2'],
    ),
    Lesson(
      title: 'Checkmate',
      caption: 'The king is attacked and cannot escape. Checkmate wins!',
      fen: 'r1bqkb1r/pppp1ppp/2n2n2/4p2Q/2B1P3/8/PPPP1PPP/RNB1K1NR w KQkq - 4 4',
      moves: ['h5f7'],
    ),
    Lesson(
      title: 'Castling',
      caption: 'King moves two squares; the rook jumps to its other side.',
      fen: 'r3k2r/pppppppp/8/8/8/8/PPPPPPPP/R3K2R w KQkq - 0 1',
      moves: ['e1g1', 'e8c8'],
    ),
    Lesson(
      title: 'En Passant',
      caption: 'A pawn that jumps two squares can be captured as if it moved one.',
      fen: 'k7/3p4/8/4P3/8/8/8/7K b - - 0 1',
      moves: ['d7d5', 'e5d6'],
    ),
    Lesson(
      title: 'Promotion',
      caption: 'A pawn reaching the last row becomes a queen (or other piece).',
      fen: '8/4P3/8/k7/8/8/8/7K w - - 0 1',
      moves: ['e7e8q'],
    ),
    Lesson(
      title: 'Stalemate',
      caption: 'No legal move but not in check: the game is a draw.',
      fen: 'k7/8/2K5/8/8/8/8/1Q6 w - - 0 1',
      moves: ['b1b6'],
    ),
  ];
}
