import 'dart:math' as math;

import '../../../shared/models/ai_difficulty.dart';
import '../../../shared/models/time_control.dart';

/// Decides how long the computer "thinks" before playing, so its clock runs
/// down like a human opponent's instead of replying instantly.
///
/// Stockfish finds its move in well under a second; the rest of the planned
/// time is spent waiting. The plan follows how people use a clock:
/// quick, book-like opening moves; longer thinks in the middlegame sized to
/// the time left; fast replies to checks, captures and forced moves; and
/// short moves when the clock is low.
class AiThinkTime {
  AiThinkTime({math.Random? random}) : _random = random ?? math.Random();

  final math.Random _random;

  Duration plan({
    required TimeControl timeControl,
    required Duration? remaining,
    required AiDifficulty difficulty,
    required int aiMoveNumber,
    required int legalMoveCount,
    required bool replyToForcing,
  }) {
    // Uniform 0..1 sampled twice, averaged: centred, but still varied.
    double jitter() => (_random.nextDouble() + _random.nextDouble()) / 2;

    if (legalMoveCount <= 1) return _secs(0.6 + 0.6 * jitter());

    final initial = timeControl.initialDuration;
    if (initial == null || remaining == null) {
      // No clock: a natural pause, longer for stronger levels.
      final base = 1.2 + 1.0 * _strength(difficulty);
      return _secs(base * (0.6 + 0.9 * jitter()));
    }

    final left = remaining.inMilliseconds / 1000.0;
    final inc = timeControl.increment.inMilliseconds / 1000.0;

    // Low on time: play fast, as people do.
    if (left < 20) return _secs(math.min(0.4 + 1.2 * jitter(), left * 0.15));

    // Opening moves are known by heart.
    if (aiMoveNumber <= 4) {
      return _secs(math.min(0.8 + (1.0 + aiMoveNumber * 0.6) * jitter(), left * 0.03));
    }

    // Spread the remaining time over the moves still expected.
    final movesLeft = math.max(18, 40 - aiMoveNumber);
    var think = (left / movesLeft + inc * 0.8) * (0.55 + 0.35 * _strength(difficulty));

    // Mostly near the average, sometimes a long think on a critical move.
    think *= 0.45 + 1.1 * jitter();
    if (_random.nextDouble() < 0.12) think *= 1.8;
    if (replyToForcing) think *= 0.5;

    final cap = left * 0.12 + inc * 0.8;
    return _secs(think.clamp(1.0, math.max(1.0, cap)));
  }

  /// 0 for Easy up to 1 for Expert.
  static double _strength(AiDifficulty d) =>
      d.index / (AiDifficulty.values.length - 1);

  static Duration _secs(double s) =>
      Duration(milliseconds: (s * 1000).round());
}
