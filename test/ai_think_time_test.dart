import 'dart:math';

import 'package:chess/features/chess_engine/domain/ai_think_time.dart';
import 'package:chess/shared/models/ai_difficulty.dart';
import 'package:chess/shared/models/time_control.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final planner = AiThinkTime(random: Random(7));

  Duration plan({
    TimeControl tc = TimeControl.rapid10,
    Duration? remaining = const Duration(minutes: 9, seconds: 30),
    int move = 12,
    int legal = 30,
    bool forcing = false,
  }) => planner.plan(
    timeControl: tc,
    remaining: remaining,
    difficulty: AiDifficulty.medium,
    aiMoveNumber: move,
    legalMoveCount: legal,
    replyToForcing: forcing,
  );

  double avgSecs(Duration Function() f) =>
      List.generate(400, (_) => f().inMilliseconds).reduce((a, b) => a + b) /
      400 /
      1000;

  test('middlegame moves in a 10-minute game take human-like time', () {
    final avg = avgSecs(plan);
    expect(avg, inInclusiveRange(8, 20));
  });

  test('a full 10-minute game uses a realistic share of the clock', () {
    var left = const Duration(minutes: 10);
    for (var move = 1; move <= 40; move++) {
      left -= plan(remaining: left, move: move);
    }
    final used = const Duration(minutes: 10) - left;
    expect(used.inSeconds, inInclusiveRange(240, 540));
  });

  test('opening, forced and low-time moves are quick', () {
    expect(avgSecs(() => plan(move: 2)), lessThan(3.5));
    expect(plan(legal: 1).inMilliseconds, lessThanOrEqualTo(1200));
    expect(avgSecs(() => plan(remaining: const Duration(seconds: 15))),
        lessThan(2.3));
    expect(avgSecs(() => plan(forcing: true)), lessThan(avgSecs(plan)));
  });

  test('never spends more than a small share of the remaining time', () {
    for (var i = 0; i < 500; i++) {
      final d = plan(remaining: const Duration(seconds: 60));
      expect(d.inMilliseconds, lessThanOrEqualTo(60 * 120));
    }
  });

  test('untimed games still pause briefly', () {
    final avg = avgSecs(() => plan(tc: TimeControl.untimed, remaining: null));
    expect(avg, inInclusiveRange(1, 4));
  });
}
