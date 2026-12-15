import 'package:dartchess/dartchess.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../chessboard/domain/board_theme.dart';
import '../../chessboard/presentation/widgets/chess_board_3d_widget.dart';
import '../../chessboard/presentation/widgets/chess_board_widget.dart';
import '../../settings/presentation/settings_provider.dart';
import '../domain/game_record.dart';
import '../domain/pgn_builder.dart';

/// Steps through a saved game move by move.
class GameReplayScreen extends ConsumerStatefulWidget {
  const GameReplayScreen({super.key, required this.record});

  final GameRecord record;

  @override
  ConsumerState<GameReplayScreen> createState() => _GameReplayScreenState();
}

class _GameReplayScreenState extends ConsumerState<GameReplayScreen> {
  late final ({
    List<Position> positions,
    List<NormalMove> moves,
    List<String> sans,
  })
  _game = replayPgn(widget.record.pgn);
  late int _ply = _game.moves.length; // open on the final position
  final ScrollController _moveScroll = ScrollController();

  int get _last => _game.moves.length;

  void _goTo(int ply) {
    setState(() => _ply = ply.clamp(0, _last));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_moveScroll.hasClients || _last == 0) return;
      final max = _moveScroll.position.maxScrollExtent;
      _moveScroll.animateTo(
        (max * _ply / _last).clamp(0, max),
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  void dispose() {
    _moveScroll.dispose();
    super.dispose();
  }

  Future<void> _copyPgn() async {
    await Clipboard.setData(ClipboardData(text: widget.record.pgn));
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('PGN copied to clipboard')));
  }

  @override
  Widget build(BuildContext context) {
    final use3D = ref.watch(settingsProvider).use3DBoard;
    final boardStyle = ref.watch(settingsProvider).boardStyle;
    final record = widget.record;
    final orientation = record.playerColor == 'black' ? Side.black : Side.white;
    final position = _game.positions[_ply];
    final lastMove = _ply == 0 ? null : _game.moves[_ply - 1];

    final board = use3D
        ? ChessBoard3DWidget(
            boardStyle: boardStyle,
            position: position,
            orientation: orientation,
            lastMove: lastMove,
            interactive: false,
            onSquareTap: (_) {},
          )
        : ChessBoardWidget(
            boardTheme: BoardTheme.forStyle(boardStyle),
            position: position,
            orientation: orientation,
            lastMove: lastMove,
            interactive: false,
            onSquareTap: (_) {},
          );

    return AppScaffold(
      title: 'Replay',
      actions: [
        IconButton(
          tooltip: 'Copy PGN',
          icon: const Icon(Icons.copy_rounded),
          onPressed: _copyPgn,
        ),
      ],
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(
              '${record.resultLabel} · ${record.terminationLabel}',
              style: const TextStyle(
                color: AppTheme.goldAccent,
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
          ),
          Expanded(child: Center(child: board)),
          SizedBox(
            height: 44,
            child: _last == 0
                ? const Center(child: Text('No moves were played'))
                : ListView.builder(
                    controller: _moveScroll,
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: _last,
                    itemBuilder: (context, i) {
                      final selected = i + 1 == _ply;
                      final label = i.isEven
                          ? '${i ~/ 2 + 1}. ${_game.sans[i]}'
                          : _game.sans[i];
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: ChoiceChip(
                          label: Text(label),
                          selected: selected,
                          onSelected: (_) => _goTo(i + 1),
                        ),
                      );
                    },
                  ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                IconButton.filledTonal(
                  tooltip: 'Start',
                  iconSize: 28,
                  onPressed: _ply > 0 ? () => _goTo(0) : null,
                  icon: const Icon(Icons.first_page_rounded),
                ),
                IconButton.filledTonal(
                  tooltip: 'Previous move',
                  iconSize: 28,
                  onPressed: _ply > 0 ? () => _goTo(_ply - 1) : null,
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Text(
                  '$_ply / $_last',
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: 'Next move',
                  iconSize: 28,
                  onPressed: _ply < _last ? () => _goTo(_ply + 1) : null,
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
                IconButton.filledTonal(
                  tooltip: 'End',
                  iconSize: 28,
                  onPressed: _ply < _last ? () => _goTo(_last) : null,
                  icon: const Icon(Icons.last_page_rounded),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
