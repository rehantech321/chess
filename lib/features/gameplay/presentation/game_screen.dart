import 'package:dartchess/dartchess.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../shared/models/game_config.dart';
import '../../../shared/models/game_mode.dart';
import '../../chessboard/domain/board_theme.dart';
import '../../chessboard/presentation/widgets/chess_board_3d_widget.dart';
import '../../chessboard/presentation/widgets/chess_board_widget.dart';
import '../../settings/presentation/settings_provider.dart';
import '../domain/game_state.dart';
import '../../../core/services/sound_service.dart';
import '../../../shared/providers/core_providers.dart';
import '../../game_history/domain/game_record.dart';
import '../../game_history/domain/pgn_builder.dart';
import 'chess_clock.dart';
import 'game_controller.dart';
import 'widgets/game_ui.dart';
import 'widgets/move_history_sheet.dart';
import 'widgets/move_history_strip.dart';
import 'widgets/promotion_dialog.dart';

/// Main game screen hosting the chessboard, player bars, move notation,
/// promotion flow, AI thinking state, and match controls.
class GameScreen extends ConsumerStatefulWidget {
  const GameScreen({super.key, required this.config});

  final GameConfig config;

  @override
  ConsumerState<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends ConsumerState<GameScreen>
    with WidgetsBindingObserver {
  bool _promotionDialogOpen = false;
  bool _gameOverDialogShown = false;
  late final ChessClock _clock;
  final SoundService _sounds = SoundService();
  DateTime _gameStartedAt = DateTime.now();

  /// History id of the current game once saved (so a resumed-then-ended game
  /// updates its entry instead of creating a duplicate).
  int? _savedRecordId;

  /// 3D board loading progress, shown full screen until the board is drawn.
  final ValueNotifier<double> _boardLoad = ValueNotifier<double>(0);
  bool _boardLoaded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _sounds.load().then((_) {
      if (mounted && ref.read(settingsProvider).soundEnabled) {
        _sounds.play(GameSound.gameStart);
      }
    });
    _clock = ChessClock(
      widget.config.timeControl,
      onFlag: (side) => ref
          .read(gameControllerProvider(widget.config).notifier)
          .onTimeout(side),
    );
    final aiSide = widget.config.playerSide.opposite;
    ref.read(gameControllerProvider(widget.config).notifier)
      ..humanLikeThinking = true
      ..aiClockRemaining = () =>
          _clock.isUntimed ? null : _clock.remaining(aiSide);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clock.dispose();
    _sounds.dispose();
    _boardLoad.dispose();
    super.dispose();
  }

  /// Saves finished games to history; a restart/rematch starts a new entry.
  void _trackHistory(GameState? prev, GameState next) {
    final prevMoves = prev?.moveHistory.length ?? 0;
    if (next.moveHistory.isEmpty) {
      if (prevMoves > 0) {
        _gameStartedAt = DateTime.now();
        _savedRecordId = null;
      }
      return;
    }
    if (!(prev?.isGameOver ?? false) && next.isGameOver) {
      _saveGame(next);
    }
  }

  Future<void> _saveGame(GameState state) async {
    final now = DateTime.now();
    final record = GameRecord(
      playedAt: now,
      gameMode: widget.config.mode,
      playerColor: widget.config.playerSide.name,
      winner: state.winner?.name ?? 'draw',
      termination: state.termination.name,
      totalMoves: state.moveHistory.length,
      durationSeconds: now.difference(_gameStartedAt).inSeconds,
      pgn: buildPgn(
        state,
        date: now,
        white: _labelForSide(Side.white),
        black: _labelForSide(Side.black),
      ),
    );
    final repo = ref.read(gameHistoryRepositoryProvider);
    final container = ProviderScope.containerOf(context, listen: false);
    try {
      final existing = _savedRecordId;
      if (existing == null) {
        _savedRecordId = await repo.insert(record);
      } else {
        await repo.update(existing, record);
      }
      container.invalidate(gameHistoryProvider);
    } catch (e) {
      debugPrint('Could not save game to history: $e');
    }
  }

  /// Plays the sound effect for a game event (respects the sound setting).
  void _playSounds(GameState? prev, GameState next) {
    if (!ref.read(settingsProvider).soundEnabled) return;
    final prevMoves = prev?.moveHistory.length ?? 0;
    final nextMoves = next.moveHistory.length;

    if (nextMoves > prevMoves) {
      final move = next.moveHistory.last;
      final sound = move.isCheckmate
          ? GameSound.checkmate
          : next.isGameOver
          ? GameSound
                .gameEnd // stalemate / draw on this move
          : move.isCheck
          ? GameSound.check
          : move.capturedPiece != null
          ? GameSound.capture
          : GameSound.move;
      _sounds.play(sound);
    } else if (nextMoves == 0 && prevMoves > 0) {
      _sounds.play(GameSound.gameStart); // restart / rematch
    } else if (!(prev?.isGameOver ?? false) && next.isGameOver) {
      _sounds.play(GameSound.gameEnd); // resignation, timeout, draw claim
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      ref.read(gameControllerProvider(widget.config).notifier).stopAiSearch();
      // The engine stops while backgrounded, so its clock must not keep running.
      _clock.pause();
    } else if (state == AppLifecycleState.resumed) {
      _resumeClock(ref.read(gameControllerProvider(widget.config)));
      // The search was cancelled when the app went to the background.
      ref.read(gameControllerProvider(widget.config).notifier).retryAiMove();
    }
  }

  /// Runs the side-to-move's clock once the game is under way (clocks start
  /// after White's first move).
  void _resumeClock(GameState state) {
    if (state.isGameOver || state.moveHistory.isEmpty) {
      _clock.pause();
    } else {
      _clock.start(state.position.turn);
    }
  }

  /// Keeps the chess clock in step with the game: moves, undo, restart, end.
  void _syncClock(GameState? prev, GameState next) {
    final prevMoves = prev?.moveHistory.length ?? 0;
    final nextMoves = next.moveHistory.length;

    if (nextMoves == 0) {
      // Restart, rematch, or undo back to the start position.
      if (prevMoves != 0) _clock.reset();
      return;
    }
    if (next.isGameOver) {
      _clock.pause();
      return;
    }
    if (nextMoves > prevMoves) {
      _clock.onMoveMade(next.moveHistory.last.playedBy, next.position.turn);
    } else if (nextMoves < prevMoves) {
      _clock.start(next.position.turn); // undo: hand the clock back
    }
  }

  Future<void> _handlePromotionPrompt(Side side) async {
    if (_promotionDialogOpen || !mounted) return;
    _promotionDialogOpen = true;
    final role = await PromotionDialog.show(context, side: side);
    _promotionDialogOpen = false;
    if (!mounted) return;

    final controller = ref.read(gameControllerProvider(widget.config).notifier);
    if (role != null) {
      controller.completePromotion(role);
    } else {
      controller.cancelPromotion();
    }
  }

  Future<void> _confirmRestart() async {
    final confirmed = await _showConfirmDialog(
      title: 'Restart Match?',
      message: 'Current board progress will be reset to the starting position.',
      confirmLabel: 'Restart',
    );
    if (confirmed && mounted) {
      _gameOverDialogShown = false;
      ref.read(gameControllerProvider(widget.config).notifier).restartGame();
    }
  }

  Future<void> _confirmResign() async {
    final confirmed = await _showConfirmDialog(
      title: 'Resign Match?',
      message: 'This will forfeit the current game to your opponent.',
      confirmLabel: 'Resign',
      isDestructive: true,
    );
    if (confirmed && mounted) {
      ref.read(gameControllerProvider(widget.config).notifier).resign();
    }
  }

  Future<bool> _showConfirmDialog({
    required String title,
    required String message,
    required String confirmLabel,
    bool isDestructive = false,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surfaceDark,
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: isDestructive
                ? ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.dangerColor,
                    foregroundColor: AppTheme.textPrimary,
                  )
                : null,
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  Future<void> _showGameOverDialog(GameState state) async {
    if (_gameOverDialogShown || !mounted) return;
    _gameOverDialogShown = true;

    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surfaceDark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: AppTheme.goldAccent.withValues(alpha: 0.45)),
        ),
        title: const Text('Game Over'),
        content: Text(
          state.statusLabel,
          style: const TextStyle(color: AppTheme.textPrimary, fontSize: 16),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Inspect Board'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              _gameOverDialogShown = false;
              ref
                  .read(gameControllerProvider(widget.config).notifier)
                  .restartGame();
            },
            child: const Text('Rematch'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final gameState = ref.watch(gameControllerProvider(widget.config));
    final controller = ref.read(gameControllerProvider(widget.config).notifier);
    final settings = ref.watch(settingsProvider);

    ref.listen<GameState>(gameControllerProvider(widget.config), (prev, next) {
      _syncClock(prev, next);
      _playSounds(prev, next);
      _trackHistory(prev, next);
      if (prev?.pendingPromotion == null && next.pendingPromotion != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _handlePromotionPrompt(next.position.turn);
        });
      }
      if (!(prev?.isGameOver ?? false) && next.isGameOver) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _showGameOverDialog(next);
        });
      }
      if ((prev?.isGameOver ?? false) && !next.isGameOver) {
        _gameOverDialogShown = false;
      }
    });

    final topSide = gameState.orientation.opposite;
    final bottomSide = gameState.orientation;
    final boardInteractive =
        !gameState.isGameOver &&
        !gameState.isAiThinking &&
        !gameState.isComputerTurn;

    final headerActions = <Widget>[
      if (widget.config.mode == GameMode.twoPlayer)
        SlateRoundButton(
          tooltip: gameState.autoFlipEnabled ? 'Auto-Flip On' : 'Auto-Flip Off',
          onPressed: controller.toggleAutoFlip,
          icon: Icons.autorenew_rounded,
          iconColor: gameState.autoFlipEnabled ? Slate.gold : Slate.text,
        ),
      SlateRoundButton(
        tooltip: 'Toggle Sound',
        onPressed: () => ref
            .read(settingsProvider.notifier)
            .toggleSound(!settings.soundEnabled),
        icon: settings.soundEnabled
            ? Icons.volume_up_rounded
            : Icons.volume_off_rounded,
      ),
      SlateRoundButton(
        tooltip: 'Settings',
        onPressed: () => Navigator.of(context).pushNamed(AppRoutes.settings),
        icon: Icons.settings_rounded,
      ),
    ];

    final Widget boardWidget = settings.use3DBoard
        ? ChessBoard3DWidget(
            boardStyle: settings.boardStyle,
            position: gameState.position,
            orientation: gameState.orientation,
            selectedSquare: gameState.selectedSquare,
            legalDestinations: gameState.legalDestinations,
            lastMove: gameState.lastMove,
            showLegalMoves: settings.showLegalMoves,
            interactive: boardInteractive,
            onSquareTap: controller.onSquareTap,
            onLoadProgress: (value) {
              if (value > _boardLoad.value) _boardLoad.value = value;
            },
          )
        : ChessBoardWidget(
            boardTheme: BoardTheme.forStyle(settings.boardStyle),
            position: gameState.position,
            orientation: gameState.orientation,
            selectedSquare: gameState.selectedSquare,
            legalDestinations: gameState.legalDestinations,
            lastMove: gameState.lastMove,
            showCoordinates: settings.showCoordinates,
            showLegalMoves: settings.showLegalMoves,
            animationsEnabled: settings.animationsEnabled,
            animateLastMove: gameState.animateLastMove,
            interactive: boardInteractive,
            onSquareTap: controller.onSquareTap,
            onPieceDrop: controller.onPieceDrop,
          );

    PlayerCard playerCard(Side side) => PlayerCard(
      name: _labelForSide(side),
      side: side,
      isComputer:
          widget.config.mode == GameMode.vsComputer &&
          side != widget.config.playerSide,
      isActiveTurn: !gameState.isGameOver && gameState.position.turn == side,
      isThinking:
          gameState.isAiThinking &&
          widget.config.mode == GameMode.vsComputer &&
          side != widget.config.playerSide,
      clock: _clock,
      capturedPieces: side == Side.white
          ? gameState.capturedByWhite
          : gameState.capturedByBlack,
      advantage: _advantageForSide(gameState, side),
    );

    final tiles = [
      ControlTile(
        tooltip: 'Undo Move',
        icon: Icons.undo_rounded,
        onPressed: gameState.canUndo ? () => controller.undoMove() : null,
      ),
      ControlTile(
        tooltip: 'Flip Board',
        onPressed: controller.flipBoard,
        icon: Icons.swap_vert_rounded,
      ),
      ControlTile(
        tooltip: 'Restart Game',
        icon: Icons.refresh_rounded,
        onPressed: _confirmRestart,
      ),
      if (widget.config.mode != GameMode.practice)
        ControlTile(
          tooltip: 'Resign',
          icon: Icons.flag_rounded,
          onPressed: gameState.isGameOver ? null : _confirmResign,
        ),
    ];
    final controls = Row(
      children: [
        for (var i = 0; i < tiles.length; i++) ...[
          if (i > 0) const SizedBox(width: 12),
          Expanded(child: tiles[i]),
        ],
      ],
    );

    // Only shown when something needs the player's attention.
    final notices = <Widget>[
      if (gameState.aiErrorMessage != null && !gameState.isGameOver)
        _Notice(
          text: gameState.aiErrorMessage!,
          actionLabel: 'Retry',
          onAction: controller.retryAiMove,
          isError: true,
        ),
      if (gameState.canClaimFiftyMoveDraw && !gameState.isGameOver)
        _Notice(
          text: '50-move rule',
          actionLabel: 'Claim Draw',
          onAction: controller.claimFiftyMoveDraw,
        ),
    ];

    final screen = Scaffold(
      backgroundColor: Slate.bgBottom,
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: Slate.background),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final header = Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                child: Row(
                  children: [
                    SlateRoundButton(
                      tooltip: 'Back',
                      icon: Icons.arrow_back_ios_new_rounded,
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                    const Spacer(),
                    for (var i = 0; i < headerActions.length; i++) ...[
                      if (i > 0) const SizedBox(width: 12),
                      headerActions[i],
                    ],
                  ],
                ),
              );

              if (constraints.maxWidth > constraints.maxHeight) {
                return Column(
                  children: [
                    header,
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 0, 16, 12),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 6,
                              child: Center(child: boardWidget),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              flex: 4,
                              child: SingleChildScrollView(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    playerCard(topSide),
                                    const SizedBox(height: 12),
                                    MoveHistoryStrip(
                                      moves: gameState.moveHistory,
                                      onTap: () => MoveHistorySheet.show(
                                        context,
                                        moves: gameState.moveHistory,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    playerCard(bottomSide),
                                    for (final n in notices) ...[
                                      const SizedBox(height: 10),
                                      n,
                                    ],
                                    const SizedBox(height: 12),
                                    controls,
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              }

              return Column(
                children: [
                  header,
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                    child: playerCard(topSide),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Center(child: boardWidget),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: playerCard(bottomSide),
                  ),
                  for (final n in notices)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                      child: n,
                    ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                    child: controls,
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );

    if (!settings.use3DBoard || _boardLoaded) return screen;
    // The 3D board loads underneath; the overlay covers the whole screen with
    // a percentage until its first frame is drawn.
    return Stack(
      fit: StackFit.expand,
      children: [
        screen,
        BoardLoadingOverlay(
          progress: _boardLoad,
          onFinished: () {
            if (mounted) setState(() => _boardLoaded = true);
          },
        ),
      ],
    );
  }

  int _advantageForSide(GameState state, Side side) {
    final adv = state.materialAdvantage;
    if (side == Side.white && adv > 0) return adv;
    if (side == Side.black && adv < 0) return -adv;
    return 0;
  }

  String _labelForSide(Side side) {
    return switch (widget.config.mode) {
      GameMode.vsComputer =>
        side == widget.config.playerSide ? 'You' : 'Computer',
      GameMode.twoPlayer => side == Side.white ? 'Player 1' : 'Player 2',
      GameMode.practice => side == Side.white ? 'White' : 'Black',
    };
  }
}

/// Slim banner for an engine error or a draw claim.
class _Notice extends StatelessWidget {
  const _Notice({
    required this.text,
    required this.actionLabel,
    required this.onAction,
    this.isError = false,
  });

  final String text;
  final String actionLabel;
  final VoidCallback onAction;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 4, 6, 4),
      decoration: BoxDecoration(
        color: Slate.panel,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: isError ? Slate.danger : Slate.text,
                fontSize: 14,
              ),
            ),
          ),
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(foregroundColor: Slate.gold),
            child: Text(actionLabel),
          ),
        ],
      ),
    );
  }
}
