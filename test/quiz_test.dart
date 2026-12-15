import 'package:chess/features/learn/domain/lessons.dart';
import 'package:chess/features/quiz/domain/mate_solver.dart';
import 'package:chess/features/quiz/domain/puzzles.dart';
import 'package:dartchess/dartchess.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final lesson in Lessons.all) {
    test('lesson "${lesson.title}" demo is legal', () {
      final frames = buildDemo(lesson);
      expect(frames.length, 1 + lesson.moves.length * 2);
    });
  }

  test('checkmate and stalemate lessons end as described', () {
    Position end(String title) =>
        buildDemo(Lessons.all.firstWhere((l) => l.title == title)).last.position;
    expect(end('Checkmate').isCheckmate, isTrue);
    expect(end('Stalemate').isStalemate, isTrue);
    expect(end('En Passant').board.pieceAt(Square.d5), isNull);
    expect(end('Promotion').board.pieceAt(Square.e8), Piece.whiteQueen);
    expect(end('Castling').board.pieceAt(Square.g1), Piece.whiteKing);
  });

  for (final puzzle in Puzzles.all) {
    test('${puzzle.id}: forced mate in exactly ${puzzle.mateIn}', () {
      final position = puzzle.position;
      expect(position.isGameOver, isFalse);
      expect(
        MateSolver.canForceMate(position, puzzle.mateIn),
        isTrue,
        reason: 'no mate in ${puzzle.mateIn}',
      );
      if (puzzle.mateIn > 1) {
        expect(
          MateSolver.canForceMate(position, puzzle.mateIn - 1),
          isFalse,
          reason: 'a shorter mate exists',
        );
      }
    });
  }

  test('puzzle ids are unique', () {
    final ids = Puzzles.all.map((p) => p.id).toSet();
    expect(ids.length, Puzzles.all.length);
  });

  test('any mating move is accepted, non-mating moves are not', () {
    final p = Puzzles.mateInOne.first.position; // back-rank: Ra8#
    expect(
      MateSolver.isWinningMove(p, NormalMove.fromUci('a1a8'), 1),
      isTrue,
    );
    expect(
      MateSolver.isWinningMove(p, NormalMove.fromUci('a1a7'), 1),
      isFalse,
    );
  });
}
