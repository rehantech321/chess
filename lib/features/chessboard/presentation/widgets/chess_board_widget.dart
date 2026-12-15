import 'dart:math' as math;

import 'package:dartchess/dartchess.dart';
import 'package:flutter/material.dart';

import '../../domain/board_theme.dart';
import 'board_square.dart';
import 'chess_piece_widget.dart';

/// Responsive 8x8 wooden chessboard with highlights, rotation, tap & drag input,
/// and smooth piece movement animations.
class ChessBoardWidget extends StatefulWidget {
  const ChessBoardWidget({
    super.key,
    required this.position,
    required this.orientation,
    required this.onSquareTap,
    this.onPieceDrop,
    this.selectedSquare,
    this.legalDestinations = const {},
    this.lastMove,
    this.boardTheme = BoardTheme.royalWalnut,
    this.showCoordinates = true,
    this.showLegalMoves = true,
    this.animationsEnabled = true,
    this.interactive = true,
    this.animateLastMove = true,
  });

  final Position position;
  final Side orientation;
  final ValueChanged<Square> onSquareTap;
  final void Function(Square from, Square to)? onPieceDrop;
  final Square? selectedSquare;
  final Set<Square> legalDestinations;
  final NormalMove? lastMove;
  final BoardTheme boardTheme;
  final bool showCoordinates;
  final bool showLegalMoves;
  final bool animationsEnabled;
  final bool interactive;
  final bool animateLastMove;

  @override
  State<ChessBoardWidget> createState() => _ChessBoardWidgetState();
}

class _ChessBoardWidgetState extends State<ChessBoardWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _moveController;
  late final Animation<double> _moveCurve;
  NormalMove? _animatingMove;
  bool _precached = false;

  @override
  void initState() {
    super.initState();
    _moveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 210),
    );
    _moveCurve = CurvedAnimation(
      parent: _moveController,
      curve: Curves.easeOutCubic,
    );
    _moveController.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() => _animatingMove = null);
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_precached) {
      _precached = true;
      ChessPieceWidget.precacheAll(context);
    }
  }

  @override
  void didUpdateWidget(covariant ChessBoardWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    final moveChanged = widget.lastMove != oldWidget.lastMove;
    final boardChanged = widget.position.board != oldWidget.position.board;

    if (moveChanged &&
        boardChanged &&
        widget.lastMove != null &&
        widget.animationsEnabled &&
        widget.animateLastMove) {
      _animatingMove = widget.lastMove;
      _moveController.forward(from: 0);
    } else if (!widget.animationsEnabled && _moveController.isAnimating) {
      _moveController.stop();
      _animatingMove = null;
    }
  }

  @override
  void dispose() {
    _moveController.dispose();
    super.dispose();
  }

  (int col, int row) _squareToGrid(Square square) {
    if (widget.orientation == Side.white) {
      return (square.file.value, 7 - square.rank.value);
    }
    return (7 - square.file.value, square.rank.value);
  }

  Square _gridToSquare(int col, int row) {
    final file = widget.orientation == Side.white ? col : 7 - col;
    final rank = widget.orientation == Side.white ? 7 - row : row;
    return Square.fromCoords(File(file), Rank(rank));
  }

  @override
  Widget build(BuildContext context) {
    final checkSquare = widget.position.isCheck
        ? widget.position.board.kingOf(widget.position.turn)
        : null;

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxSide = math.min(constraints.maxWidth, constraints.maxHeight);
        const framePadding = 6.0;
        const borderWidth = 1.5;
        final innerAvailable = math.max(
          0.0,
          maxSide - (framePadding + borderWidth) * 2,
        );
        final squareSize = (innerAvailable / 8.0).floorToDouble();
        final boardSide = squareSize * 8.0;
        final outerSide = boardSide + (framePadding + borderWidth) * 2;

        return Center(
          child: Container(
            width: outerSide,
            height: outerSide,
            padding: const EdgeInsets.all(framePadding),
            decoration: BoxDecoration(
              color: widget.boardTheme.frameColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color:
                    Color.lerp(
                      widget.boardTheme.frameColor,
                      Colors.white,
                      0.12,
                    ) ??
                    widget.boardTheme.frameColor,
                width: borderWidth,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.45),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(7),
              child: SizedBox(
                width: boardSide,
                height: boardSide,
                child: Stack(
                  children: [
                    // Layer 1: 8x8 Wooden Square Grid + Highlights + Drop Targets
                    Column(
                      children: List.generate(8, (row) {
                        return Row(
                          children: List.generate(8, (col) {
                            final square = _gridToSquare(col, row);
                            final isSelected = widget.selectedSquare == square;
                            final isLastMove =
                                widget.lastMove?.from == square ||
                                widget.lastMove?.to == square;
                            final isInCheck = checkSquare == square;
                            final isLegalTarget =
                                widget.showLegalMoves &&
                                widget.legalDestinations.contains(square);
                            final hasPiece =
                                widget.position.board.pieceAt(square) != null;

                            final squareWidget = BoardSquare(
                              key: ValueKey('square_${square.name}'),
                              square: square,
                              squareSize: squareSize,
                              boardTheme: widget.boardTheme,
                              isSelected: isSelected,
                              isLastMove: isLastMove,
                              isInCheck: isInCheck,
                              isLegalTarget: isLegalTarget,
                              hasPiece: hasPiece,
                              showFileLabel: widget.showCoordinates && row == 7,
                              showRankLabel: widget.showCoordinates && col == 0,
                              onTap: widget.interactive
                                  ? () => widget.onSquareTap(square)
                                  : () {},
                            );

                            if (!widget.interactive ||
                                widget.onPieceDrop == null) {
                              return squareWidget;
                            }

                            return DragTarget<Square>(
                              onWillAcceptWithDetails: (details) =>
                                  details.data != square,
                              onAcceptWithDetails: (details) {
                                widget.onPieceDrop!(details.data, square);
                              },
                              builder: (_, candidateData, _) {
                                final isHovered = candidateData.isNotEmpty;
                                if (!isHovered) return squareWidget;
                                return Stack(
                                  children: [
                                    squareWidget,
                                    IgnorePointer(
                                      child: Container(
                                        width: squareSize,
                                        height: squareSize,
                                        decoration: BoxDecoration(
                                          border: Border.all(
                                            color: widget
                                                .boardTheme
                                                .selectedSquare,
                                            width: 2.5,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            );
                          }),
                        );
                      }),
                    ),

                    // Layer 2: Positioned Pieces (including animated last move)
                    ..._buildPieceOverlays(squareSize),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  List<Widget> _buildPieceOverlays(double squareSize) {
    final widgets = <Widget>[];
    final board = widget.position.board;

    for (final square in Square.values) {
      final piece = board.pieceAt(square);
      if (piece == null) continue;

      final (toCol, toRow) = _squareToGrid(square);
      final targetLeft = toCol * squareSize;
      final targetTop = toRow * squareSize;

      final pieceWidget = ChessPieceWidget(piece: piece, size: squareSize);

      final isAnimatingThisPiece =
          _animatingMove != null &&
          _animatingMove!.to == square &&
          _moveController.isAnimating;

      if (isAnimatingThisPiece) {
        final (fromCol, fromRow) = _squareToGrid(_animatingMove!.from);
        final startLeft = fromCol * squareSize;
        final startTop = fromRow * squareSize;

        widgets.add(
          AnimatedBuilder(
            key: ValueKey('anim_${square.name}'),
            animation: _moveCurve,
            builder: (context, child) {
              final t = _moveCurve.value;
              final left = startLeft + (targetLeft - startLeft) * t;
              final top = startTop + (targetTop - startTop) * t;
              return Positioned(
                left: left,
                top: top,
                width: squareSize,
                height: squareSize,
                child: IgnorePointer(child: child),
              );
            },
            child: pieceWidget,
          ),
        );
        continue;
      }

      final canDrag =
          widget.interactive &&
          widget.onPieceDrop != null &&
          piece.color == widget.position.turn;

      widgets.add(
        Positioned(
          key: ValueKey('piece_${square.name}'),
          left: targetLeft,
          top: targetTop,
          width: squareSize,
          height: squareSize,
          child: canDrag
              ? Draggable<Square>(
                  data: square,
                  onDragStarted: () {
                    if (widget.selectedSquare != square) {
                      widget.onSquareTap(square);
                    }
                  },
                  feedback: IgnorePointer(
                    child: Transform.scale(
                      scale: 1.12,
                      child: ChessPieceWidget(piece: piece, size: squareSize),
                    ),
                  ),
                  childWhenDragging: const SizedBox.shrink(),
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTap: () => widget.onSquareTap(square),
                    child: pieceWidget,
                  ),
                )
              : IgnorePointer(child: pieceWidget),
        ),
      );
    }

    return widgets;
  }
}
