import 'package:flutter/material.dart';

import '../../../../shared/widgets/luxury_widgets.dart';
import '../../domain/game_state.dart';

/// Compact horizontal SAN move history strip that opens the full sheet on tap.
class MoveHistoryStrip extends StatefulWidget {
  const MoveHistoryStrip({super.key, required this.moves, this.onTap});

  final List<MoveHistoryEntry> moves;
  final VoidCallback? onTap;

  @override
  State<MoveHistoryStrip> createState() => _MoveHistoryStripState();
}

class _MoveHistoryStripState extends State<MoveHistoryStrip> {
  final ScrollController _scrollController = ScrollController();

  @override
  void didUpdateWidget(covariant MoveHistoryStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.moves.length != oldWidget.moves.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pairs = <String>[];
    for (var i = 0; i < widget.moves.length; i += 2) {
      final moveNum = (i ~/ 2) + 1;
      final whiteSan = widget.moves[i].san;
      final blackSan = i + 1 < widget.moves.length
          ? ' ${widget.moves[i + 1].san}'
          : '';
      pairs.add('$moveNum. $whiteSan$blackSan');
    }

    return GestureDetector(
      onTap: widget.onTap,
      child: GoldFramedPanel(
        radius: 20,
        borderWidth: 1.2,
        padding: EdgeInsets.zero,
        child: SizedBox(
          height: 42,
          child: Row(
            children: [
              Expanded(
                child: widget.moves.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16),
                        child: Text(
                          'Make a move to begin notation',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Lux.creamMuted,
                            fontSize: 14.5,
                          ),
                        ),
                      )
                    : ListView.separated(
                        controller: _scrollController,
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 11,
                        ),
                        itemCount: pairs.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 12),
                        itemBuilder: (context, index) {
                          final isLatest = index == pairs.length - 1;
                          return Text(
                            pairs[index],
                            style: TextStyle(
                              color: isLatest ? Lux.goldText : Lux.cream,
                              fontSize: 14,
                              fontWeight: isLatest
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          );
                        },
                      ),
              ),
              const GoldVerticalDivider(height: 28),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 14),
                child: Icon(
                  Icons.format_list_bulleted_rounded,
                  size: 24,
                  color: Lux.cream,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
