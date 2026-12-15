import 'package:dartchess/dartchess.dart';
import 'package:flutter/material.dart';

import '../../../../core/constants/app_constants.dart';

/// Renders a custom 3D wooden chess piece from transparent PNG assets.
class ChessPieceWidget extends StatelessWidget {
  const ChessPieceWidget({super.key, required this.piece, required this.size});

  final Piece piece;
  final double size;

  /// Pre-warms all 12 piece PNG assets in Flutter's image cache.
  static Future<void> precacheAll(BuildContext context) async {
    final futures = <Future<void>>[];
    for (final side in Side.values) {
      for (final role in Role.values) {
        final provider = AssetImage(AppConstants.pieceAssetPath(side, role));
        futures.add(precacheImage(provider, context).catchError((_) {}));
      }
    }
    await Future.wait(futures);
  }

  /// Scale applied to the full PNG canvas relative to the square size.
  ///
  /// The source art is a 1376x768 transparent canvas. The tallest piece (the
  /// king) occupies ~699 of those 768 vertical pixels, so rendering the whole
  /// canvas at `1.044 x` the square makes the king's visible body fill ~95% of
  /// the square (0.95 * 768 / 699). Every other piece is scaled by the same
  /// factor, preserving the set's natural relative heights (pawns shorter than
  /// kings). The excess over 100% is transparent padding, so nothing is clipped.
  static const double _canvasScale = 1.044;

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final targetHeight = (size * _canvasScale).clamp(16.0, 640.0);
    final decodedHeight = (targetHeight * dpr).round().clamp(32, 768);
    final assetPath = AppConstants.pieceAssetPath(piece.color, piece.role);

    // The piece sits centered in a wide transparent canvas. OverflowBox +
    // fitHeight scales that canvas so the piece body reaches ~95% of the square;
    // the canvas is allowed to overflow the square (into its own padding) both
    // vertically and horizontally so the piece is never shrunk to fit.
    return SizedBox(
      width: size,
      height: size,
      child: ClipRect(
        child: Center(
          child: OverflowBox(
            minWidth: 0,
            maxWidth: size * 2.6,
            minHeight: targetHeight,
            maxHeight: targetHeight,
            child: Image.asset(
              assetPath,
              height: targetHeight,
              fit: BoxFit.fitHeight,
              cacheHeight: decodedHeight,
              filterQuality: FilterQuality.medium,
              gaplessPlayback: true,
              excludeFromSemantics: true,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
        ),
      ),
    );
  }
}
