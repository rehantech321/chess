import 'package:dartchess/dartchess.dart';
import 'package:flutter/foundation.dart';

import 'ai_difficulty.dart';
import 'game_mode.dart';
import 'time_control.dart';

/// Player side selection in setup UI, including random assignment.
enum PlayerColorChoice {
  white('White'),
  random('Random'),
  black('Black');

  const PlayerColorChoice(this.label);

  final String label;
}

/// Complete configuration passed when starting a chess session.
@immutable
class GameConfig {
  const GameConfig({
    required this.mode,
    this.playerSide = Side.white,
    this.difficulty = AiDifficulty.medium,
    this.timeControl = TimeControl.rapid10,
    this.autoFlipBoard = false,
  });

  final GameMode mode;
  final Side playerSide;
  final AiDifficulty difficulty;
  final TimeControl timeControl;
  final bool autoFlipBoard;

  factory GameConfig.practice() {
    return const GameConfig(
      mode: GameMode.practice,
      playerSide: Side.white,
      timeControl: TimeControl.untimed,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is GameConfig &&
            runtimeType == other.runtimeType &&
            mode == other.mode &&
            playerSide == other.playerSide &&
            difficulty == other.difficulty &&
            timeControl == other.timeControl &&
            autoFlipBoard == other.autoFlipBoard;
  }

  @override
  int get hashCode => Object.hash(
    mode,
    playerSide,
    difficulty,
    timeControl,
    autoFlipBoard,
  );
}
