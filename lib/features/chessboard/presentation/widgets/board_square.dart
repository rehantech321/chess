import 'package:dartchess/dartchess.dart';
import 'package:flutter/material.dart';

import '../../domain/board_theme.dart';

/// Single square on the wooden chessboard, rendering base wood tone, highlights,
/// legal move indicators, and optional algebraic coordinates.
class BoardSquare extends StatelessWidget {
  const BoardSquare({
    super.key,
    required this.square,
    required this.squareSize,
    required this.boardTheme,
    required this.isSelected,
    required this.isLastMove,
    required this.isInCheck,
    required this.isLegalTarget,
    required this.hasPiece,
    required this.showFileLabel,
    required this.showRankLabel,
    required this.onTap,
  });

  final Square square;
  final double squareSize;
  final BoardTheme boardTheme;
  final bool isSelected;
  final bool isLastMove;
  final bool isInCheck;
  final bool isLegalTarget;
  final bool hasPiece;
  final bool showFileLabel;
  final bool showRankLabel;
  final VoidCallback onTap;

  /// Light blue tint for squares the selected piece can move to.
  static const Color legalTargetColor = Color(0xFF7CC8FF);

  bool get _isLightSquare => (square.file + square.rank).isOdd;

  Color _resolveBackgroundColor() {
    if (isSelected) {
      return boardTheme.selectedSquare;
    }
    if (isLastMove) {
      return _isLightSquare
          ? boardTheme.lastMoveLight
          : boardTheme.lastMoveDark;
    }
    return _isLightSquare ? boardTheme.lightSquare : boardTheme.darkSquare;
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = _resolveBackgroundColor();
    final coordinateColor = _isLightSquare
        ? boardTheme.darkSquare.withValues(alpha: 0.85)
        : boardTheme.lightSquare.withValues(alpha: 0.85);
    final labelFontSize = (squareSize * 0.21).clamp(8.0, 13.0);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: squareSize,
        height: squareSize,
        decoration: BoxDecoration(
          color: bgColor,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.lerp(bgColor, Colors.white, 0.05) ?? bgColor,
              Color.lerp(bgColor, Colors.black, 0.05) ?? bgColor,
            ],
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (isInCheck)
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    colors: [
                      boardTheme.checkHighlight.withValues(alpha: 0.92),
                      boardTheme.checkHighlight.withValues(alpha: 0.45),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.58, 1.0],
                  ),
                ),
              ),
            // Legal targets: the whole square tinted light blue (a slightly
            // stronger tint on captures).
            if (isLegalTarget)
              ColoredBox(
                color: legalTargetColor.withValues(
                  alpha: hasPiece ? 0.72 : 0.55,
                ),
              ),
            if (showRankLabel)
              Positioned(
                top: 2,
                left: 3,
                child: Text(
                  square.rank.name,
                  style: TextStyle(
                    color: coordinateColor,
                    fontSize: labelFontSize,
                    fontWeight: FontWeight.w700,
                    height: 1,
                  ),
                ),
              ),
            if (showFileLabel)
              Positioned(
                bottom: 2,
                right: 3,
                child: Text(
                  square.file.name,
                  style: TextStyle(
                    color: coordinateColor,
                    fontSize: labelFontSize,
                    fontWeight: FontWeight.w700,
                    height: 1,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
