import 'dart:async';

import 'package:dartchess/dartchess.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/services/sound_service.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../chessboard/domain/board_theme.dart';
import '../../chessboard/presentation/widgets/chess_board_3d_widget.dart';
import '../../chessboard/presentation/widgets/chess_board_widget.dart';
import '../../settings/presentation/settings_provider.dart';
import '../domain/mate_solver.dart';
import '../domain/puzzles.dart';
import 'quiz_progress.dart';

enum _Status { playing, wrong, solved }

/// Solve one puzzle by moving the pieces. Any move that keeps a forced mate is
/// accepted; the computer answers with the defender's reply.
class PuzzleScreen extends ConsumerStatefulWidget {
  const PuzzleScreen({super.key, required this.index});

  final int index;

  @override
  ConsumerState<PuzzleScreen> createState() => _PuzzleScreenState();
}

class _PuzzleScreenState extends ConsumerState<PuzzleScreen> {
  final SoundService _sounds = SoundService();
  late int _index = widget.index;

  late Position _position;
  late int _movesLeft;
  Square? _selected;
  Set<Square> _dests = const {};
  NormalMove? _lastMove;
  _Status _status = _Status.playing;
  bool _busy = false;
  int _token = 0; // invalidates pending replies after a reset

  Puzzle get _puzzle => Puzzles.all[_index];

  @override
  void initState() {
    super.initState();
    _sounds.load();
    _reset();
  }

  @override
  void dispose() {
    _token++;
    _sounds.dispose();
    super.dispose();
  }

  void _reset() {
    _token++;
    _position = _puzzle.position;
    _movesLeft = _puzzle.mateIn;
    _selected = null;
    _dests = const {};
    _lastMove = null;
    _status = _Status.playing;
    _busy = false;
  }

  void _play(GameSound sound) {
    if (ref.read(settingsProvider).soundEnabled) _sounds.play(sound);
  }

  void _select(Square? square) {
    setState(() {
      _selected = square;
      _dests = square == null
          ? const {}
          : (_position.legalMoves[square]?.squares.toSet() ?? const {});
    });
  }

  void _onTap(Square square) {
    if (_busy || _status == _Status.solved) return;
    final selected = _selected;
    if (selected != null && _dests.contains(square)) {
      _tryMove(selected, square);
      return;
    }
    final piece = _position.board.pieceAt(square);
    if (piece != null && piece.color == _position.turn && selected != square) {
      _select(square);
    } else {
      _select(null);
    }
  }

  void _onDrop(Square from, Square to) {
    if (_busy || _status == _Status.solved) return;
    if (_position.legalMoves[from]?.has(to) ?? false) {
      _tryMove(from, to);
    } else {
      _select(null);
    }
  }

  void _tryMove(Square from, Square to) {
    final piece = _position.board.pieceAt(from);
    final promotes =
        piece?.role == Role.pawn &&
        (to.rank == Rank.first || to.rank == Rank.eighth);
    final move = NormalMove(
      from: from,
      to: to,
      promotion: promotes ? Role.queen : null,
    );
    if (!_position.isLegal(move)) return;

    final before = _position;
    final correct = MateSolver.isWinningMove(before, move, _movesLeft);
    final after = before.play(move);
    final captured = before.board.pieceAt(to) != null;

    setState(() {
      _position = after;
      _lastMove = move;
      _selected = null;
      _dests = const {};
    });

    if (!correct) {
      _play(
        after.isCheck
            ? GameSound.check
            : (captured ? GameSound.capture : GameSound.move),
      );
      setState(() {
        _status = _Status.wrong;
        _busy = true;
      });
      final token = _token;
      Future<void>.delayed(const Duration(milliseconds: 900), () {
        if (!mounted || token != _token) return;
        setState(() {
          _position = before;
          _lastMove = null;
          _busy = false;
        });
      });
      return;
    }

    if (after.isCheckmate) {
      _play(GameSound.checkmate);
      setState(() => _status = _Status.solved);
      ref.read(quizProgressProvider.notifier).markSolved(_puzzle.id);
      return;
    }

    // Correct, but not mate yet: the defender replies.
    _play(
      after.isCheck
          ? GameSound.check
          : (captured ? GameSound.capture : GameSound.move),
    );
    _movesLeft--;
    setState(() {
      _status = _Status.playing;
      _busy = true;
    });
    final token = _token;
    Future<void>.delayed(const Duration(milliseconds: 700), () {
      if (!mounted || token != _token) return;
      final reply = MateSolver.bestDefence(after, _movesLeft);
      if (reply == null) return;
      final replyCaptures = after.board.pieceAt(reply.to) != null;
      final next = after.play(reply);
      _play(
        next.isCheck
            ? GameSound.check
            : (replyCaptures ? GameSound.capture : GameSound.move),
      );
      setState(() {
        _position = next;
        _lastMove = reply;
        _busy = false;
      });
    });
  }

  void _hint() {
    if (_busy || _status == _Status.solved) return;
    final move = MateSolver.findWinningMove(_position, _movesLeft);
    if (move != null) _select(move.from);
  }

  void _goTo(int index) {
    setState(() {
      _index = index;
      _reset();
    });
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final solvedIds = ref.watch(quizProgressProvider);
    final puzzle = _puzzle;
    final side = puzzle.sideToMove;
    final hasNext = _index < Puzzles.all.length - 1;

    final board = settings.use3DBoard
        ? ChessBoard3DWidget(
            boardStyle: settings.boardStyle,
            key: ValueKey('puzzle3d_$_index'),
            position: _position,
            orientation: side,
            onSquareTap: _onTap,
            selectedSquare: _selected,
            legalDestinations: _dests,
            lastMove: _lastMove,
            showLegalMoves: settings.showLegalMoves,
          )
        : ChessBoardWidget(
            boardTheme: BoardTheme.forStyle(settings.boardStyle),
            position: _position,
            orientation: side,
            onSquareTap: _onTap,
            onPieceDrop: _onDrop,
            selectedSquare: _selected,
            legalDestinations: _dests,
            lastMove: _lastMove,
            showLegalMoves: settings.showLegalMoves,
            showCoordinates: settings.showCoordinates,
            animationsEnabled: settings.animationsEnabled,
          );

    final (statusText, statusColor, statusIcon) = switch (_status) {
      _Status.solved => (
        'Solved!',
        AppTheme.goldAccent,
        Icons.emoji_events_rounded,
      ),
      _Status.wrong => (
        'Try again',
        const Color(0xFFE5675F),
        Icons.close_rounded,
      ),
      _Status.playing => (
        _movesLeft == 1
            ? 'Checkmate in 1 move'
            : 'Checkmate in $_movesLeft moves',
        AppTheme.textPrimary,
        Icons.flag_rounded,
      ),
    };

    return AppScaffold(
      title: 'Puzzle ${_index + 1}',
      actions: [
        if (solvedIds.contains(puzzle.id))
          const Padding(
            padding: EdgeInsets.only(right: 14),
            child: Icon(Icons.check_circle_rounded, color: AppTheme.goldAccent),
          ),
      ],
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: side == Side.white ? Colors.white : Colors.black,
                    border: Border.all(color: AppTheme.goldAccent, width: 1.5),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  side == Side.white ? 'White to move' : 'Black to move',
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: Row(
              key: ValueKey(statusText),
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(statusIcon, color: statusColor, size: 22),
                const SizedBox(width: 6),
                Text(
                  statusText,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(child: Center(child: board)),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => setState(_reset),
                    icon: const Icon(Icons.replay_rounded),
                    label: const Text('Retry'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _status == _Status.solved ? null : _hint,
                    icon: const Icon(Icons.lightbulb_rounded),
                    label: const Text('Hint'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: hasNext ? () => _goTo(_index + 1) : null,
                    icon: const Icon(Icons.skip_next_rounded),
                    label: const Text('Next'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
