import 'package:dartchess/dartchess.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme.dart';
import '../../../chessboard/presentation/widgets/chess_piece_widget.dart';

/// Displays captured piece thumbnails and optional net material advantage.
class CapturedPiecesBar extends StatelessWidget {
  const CapturedPiecesBar({
    super.key,
    required this.capturedPieces,
    this.advantage = 0,
  });

  final List<Piece> capturedPieces;
  final int advantage;

  @override
  Widget build(BuildContext context) {
    if (capturedPieces.isEmpty && advantage <= 0) {
      return const SizedBox(height: 20);
    }

    return SizedBox(
      height: 22,
      child: Row(
        children: [
          Flexible(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final piece in capturedPieces)
                    Padding(
                      padding: const EdgeInsets.only(right: 1),
                      child: ChessPieceWidget(piece: piece, size: 18),
                    ),
                ],
              ),
            ),
          ),
          if (advantage > 0) ...[
            const SizedBox(width: 6),
            Text(
              '+$advantage',
              style: const TextStyle(
                color: AppTheme.goldAccent,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
