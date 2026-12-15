import 'package:flutter/foundation.dart';

import 'board_style.dart';

/// Immutable user preferences stored locally via SharedPreferences.
@immutable
class AppSettings {
  const AppSettings({
    this.soundEnabled = true,
    this.animationsEnabled = true,
    this.autoFlipBoard = false,
    this.showLegalMoves = true,
    this.showCoordinates = true,
    this.use3DBoard = true,
    this.boardStyle = BoardStyle.walnut,
  });

  final bool soundEnabled;
  final bool animationsEnabled;
  final bool autoFlipBoard;
  final bool showLegalMoves;
  final bool showCoordinates;

  /// Render the game with the real-time 3D board instead of the flat 2D board.
  final bool use3DBoard;

  /// Look of the board (3D texture and 2D colours).
  final BoardStyle boardStyle;

  AppSettings copyWith({
    bool? soundEnabled,
    bool? animationsEnabled,
    bool? autoFlipBoard,
    bool? showLegalMoves,
    bool? showCoordinates,
    bool? use3DBoard,
    BoardStyle? boardStyle,
  }) {
    return AppSettings(
      soundEnabled: soundEnabled ?? this.soundEnabled,
      animationsEnabled: animationsEnabled ?? this.animationsEnabled,
      autoFlipBoard: autoFlipBoard ?? this.autoFlipBoard,
      showLegalMoves: showLegalMoves ?? this.showLegalMoves,
      showCoordinates: showCoordinates ?? this.showCoordinates,
      use3DBoard: use3DBoard ?? this.use3DBoard,
      boardStyle: boardStyle ?? this.boardStyle,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is AppSettings &&
            runtimeType == other.runtimeType &&
            soundEnabled == other.soundEnabled &&
            animationsEnabled == other.animationsEnabled &&
            autoFlipBoard == other.autoFlipBoard &&
            showLegalMoves == other.showLegalMoves &&
            showCoordinates == other.showCoordinates &&
            use3DBoard == other.use3DBoard &&
            boardStyle == other.boardStyle;
  }

  @override
  int get hashCode => Object.hash(
    soundEnabled,
    animationsEnabled,
    autoFlipBoard,
    showLegalMoves,
    showCoordinates,
    use3DBoard,
    boardStyle,
  );
}
