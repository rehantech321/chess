import 'package:dartchess/dartchess.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme.dart';
import '../../../chessboard/presentation/widgets/chess_piece_widget.dart';

/// Modal picker displayed when a pawn reaches the back rank.
class PromotionDialog extends StatelessWidget {
  const PromotionDialog({super.key, required this.side});

  final Side side;

  static const List<Role> _choices = [
    Role.queen,
    Role.rook,
    Role.bishop,
    Role.knight,
  ];

  static Future<Role?> show(BuildContext context, {required Side side}) {
    return showDialog<Role>(
      context: context,
      barrierDismissible: true,
      builder: (_) => PromotionDialog(side: side),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppTheme.surfaceDark,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: AppTheme.goldAccent.withValues(alpha: 0.45)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Promote Pawn', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 6),
            const Text(
              'Choose the piece for pawn promotion',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: _choices.map((role) {
                return Semantics(
                  button: true,
                  label: 'Promote to ${role.name}',
                  child: InkWell(
                    key: ValueKey('promote_${role.name}'),
                    onTap: () => Navigator.of(context).pop(role),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      width: 60,
                      height: 68,
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceElevated,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppTheme.dividerColor),
                      ),
                      child: ChessPieceWidget(
                        piece: Piece(color: side, role: role),
                        size: 48,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}
