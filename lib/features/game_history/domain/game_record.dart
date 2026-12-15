import 'package:flutter/foundation.dart';

import '../../../shared/models/game_mode.dart';

/// Domain model representing a completed game saved to local SQLite history.
@immutable
class GameRecord {
  const GameRecord({
    this.id,
    required this.playedAt,
    required this.gameMode,
    required this.playerColor,
    required this.winner,
    required this.termination,
    required this.totalMoves,
    required this.durationSeconds,
    required this.pgn,
  });

  final int? id;
  final DateTime playedAt;
  final GameMode gameMode;
  final String playerColor;
  final String winner;
  final String termination;
  final int totalMoves;
  final int durationSeconds;
  final String pgn;

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'played_at': playedAt.toIso8601String(),
      'game_mode': gameMode.name,
      'player_color': playerColor,
      'winner': winner,
      'termination': termination,
      'total_moves': totalMoves,
      'duration_seconds': durationSeconds,
      'pgn': pgn,
    };
  }

  /// Human-readable way the game ended.
  String get terminationLabel => switch (termination) {
    'checkmate' => 'Checkmate',
    'stalemate' => 'Stalemate',
    'insufficientMaterial' => 'Insufficient material',
    'threefoldRepetition' => 'Threefold repetition',
    'fiftyMoveRule' => '50-move rule',
    'seventyFiveMoveRule' => '75-move rule',
    'resignation' => 'Resignation',
    'timeout' => 'Out of time',
    _ => termination,
  };

  bool get isDraw => winner == 'draw';

  /// Outcome from the player's point of view where that makes sense.
  String get resultLabel {
    if (isDraw) return 'Draw';
    if (gameMode == GameMode.vsComputer) {
      return winner == playerColor ? 'You won' : 'You lost';
    }
    return winner == 'white' ? 'White won' : 'Black won';
  }

  /// +1 player win, -1 player loss, 0 draw or not applicable.
  int get outcomeForPlayer {
    if (isDraw || gameMode != GameMode.vsComputer) return 0;
    return winner == playerColor ? 1 : -1;
  }

  factory GameRecord.fromMap(Map<String, Object?> map) {
    return GameRecord(
      id: map['id'] as int?,
      playedAt: DateTime.parse(map['played_at'] as String),
      gameMode: GameMode.values.firstWhere(
        (m) => m.name == map['game_mode'],
        orElse: () => GameMode.twoPlayer,
      ),
      playerColor: map['player_color'] as String,
      winner: map['winner'] as String,
      termination: map['termination'] as String,
      totalMoves: map['total_moves'] as int,
      durationSeconds: map['duration_seconds'] as int,
      pgn: map['pgn'] as String,
    );
  }
}
