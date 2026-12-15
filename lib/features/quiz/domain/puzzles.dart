import 'package:dartchess/dartchess.dart';

/// A checkmate puzzle: the side to move mates in [mateIn] moves.
class Puzzle {
  const Puzzle({required this.id, required this.fen, required this.mateIn});

  final String id;
  final String fen;
  final int mateIn;

  Position get position => Chess.fromSetup(Setup.parseFen(fen));
  Side get sideToMove => position.turn;
}

/// Built-in puzzle set. Every puzzle is verified by `test/quiz_test.dart`
/// (a forced mate exists in exactly [Puzzle.mateIn] moves, none sooner).
abstract final class Puzzles {
  static const List<Puzzle> mateInOne = [
    Puzzle(id: 'm1_01', mateIn: 1, fen: '6k1/5ppp/8/8/8/8/8/R5K1 w - - 0 1'),
    Puzzle(id: 'm1_02', mateIn: 1, fen: 'k7/8/1K6/8/8/8/7Q/8 w - - 0 1'),
    Puzzle(id: 'm1_03', mateIn: 1, fen: '6rk/6pp/8/6N1/8/8/8/6K1 w - - 0 1'),
    Puzzle(id: 'm1_04', mateIn: 1, fen: 'r1bqkb1r/pppp1ppp/2n2n2/4p2Q/2B1P3/8/PPPP1PPP/RNB1K1NR w KQkq - 4 4'),
    Puzzle(id: 'm1_05', mateIn: 1, fen: 'rnbqkbnr/pppp1ppp/8/4p3/6P1/5P2/PPPPP2P/RNBQKBNR b KQkq - 0 2'),
    Puzzle(id: 'm1_06', mateIn: 1, fen: 'k7/7R/8/8/8/8/8/6RK w - - 0 1'),
    Puzzle(id: 'm1_07', mateIn: 1, fen: '7k/8/6K1/8/8/8/Q7/8 w - - 0 1'),
    Puzzle(id: 'm1_08', mateIn: 1, fen: '6k1/5p1p/6pB/8/8/8/1Q6/6K1 w - - 0 1'),
    Puzzle(id: 'm1_09', mateIn: 1, fen: '7k/R7/5N2/8/8/8/8/6K1 w - - 0 1'),
    Puzzle(id: 'm1_10', mateIn: 1, fen: 'r5k1/5ppp/8/8/8/8/5PPP/6K1 b - - 0 1'),
    Puzzle(id: 'm1_11', mateIn: 1, fen: '3rkr2/8/8/8/8/8/Q7/6K1 w - - 0 1'),
    Puzzle(id: 'm1_12', mateIn: 1, fen: 'k7/2P5/1K6/8/8/8/8/8 w - - 0 1'),
    Puzzle(id: 'm1_13', mateIn: 1, fen: 'r1bqkbnr/ppp2ppp/2np4/4p3/2B1P3/5Q2/PPPP1PPP/RNB1K1NR w KQkq - 0 4'),
    Puzzle(id: 'm1_14', mateIn: 1, fen: '8/8/8/8/8/1k6/3q4/K7 b - - 0 1'),
    Puzzle(id: 'm1_15', mateIn: 1, fen: '5r2/4Nppk/8/8/3R4/8/8/6K1 w - - 0 1'),
    Puzzle(id: 'm1_16', mateIn: 1, fen: '8/8/8/8/8/5k2/q7/7K b - - 0 1'),
    Puzzle(id: 'm1_17', mateIn: 1, fen: '3k4/8/3K4/8/8/8/8/7Q w - - 0 1'),
  ];

  static const List<Puzzle> mateInTwo = [
    Puzzle(id: 'm2_01', mateIn: 2, fen: '7k/8/8/8/8/8/R7/1R4K1 w - - 0 1'),
    Puzzle(id: 'm2_02', mateIn: 2, fen: '7k/8/5K2/8/8/8/8/1Q6 w - - 0 1'),
    Puzzle(id: 'm2_03', mateIn: 2, fen: 'k7/8/2K5/8/8/8/8/7R w - - 0 1'),
    Puzzle(id: 'm2_04', mateIn: 2, fen: '4kb1r/p2n1ppp/4q3/4p1B1/4P3/1Q6/PPP2PPP/2KR4 w k - 1 17'),
    Puzzle(id: 'm2_05', mateIn: 2, fen: 'r5k1/5ppp/8/8/8/8/4QPPP/4R1K1 w - - 0 1'),
    Puzzle(id: 'm2_06', mateIn: 2, fen: '4r1k1/4qppp/8/8/8/8/5PPP/R5K1 b - - 0 1'),
    Puzzle(id: 'm2_07', mateIn: 2, fen: 'r6k/6pp/7N/8/8/1Q6/8/6K1 w - - 0 1'),
    Puzzle(id: 'm2_08', mateIn: 2, fen: '7r/8/8/8/8/2k5/8/K7 b - - 0 1'),
  ];

  static const List<Puzzle> all = [...mateInOne, ...mateInTwo];
}
