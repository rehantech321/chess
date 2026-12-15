import 'package:chess/features/gameplay/presentation/chess_clock.dart';
import 'package:chess/shared/models/time_control.dart';
import 'package:dartchess/dartchess.dart';
import 'package:flutter_test/flutter_test.dart';

TimeControl _tc(Duration initial, [Duration inc = Duration.zero]) => TimeControl(
  id: 'test',
  label: 'test',
  subtitle: 'test',
  initialDuration: initial,
  increment: inc,
);

Future<void> _wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

void main() {
  // Real-time tests: compare against an independently measured elapsed time,
  // so a busy machine (slow timers) cannot make them flaky.
  const slack = Duration(milliseconds: 60);

  test('only the running side loses time', () async {
    final clock = ChessClock(_tc(const Duration(seconds: 10)));
    final watch = Stopwatch()..start();
    clock.start(Side.white);
    await _wait(400);
    final white = clock.remaining(Side.white);
    final expected = const Duration(seconds: 10) - watch.elapsed;
    expect((white - expected).abs(), lessThan(slack));
    expect(white, lessThan(const Duration(milliseconds: 9700)));
    expect(clock.remaining(Side.black), const Duration(seconds: 10));
    clock.dispose();
  });

  test('a move switches the clock and credits the increment', () async {
    final clock = ChessClock(
      _tc(const Duration(seconds: 10), const Duration(seconds: 2)),
    );
    final watch = Stopwatch()..start();
    clock.start(Side.white);
    await _wait(300);
    clock.onMoveMade(Side.white, Side.black);
    final whiteAfterMove = clock.remaining(Side.white);
    // Time left + 2s increment.
    final expected =
        const Duration(seconds: 10) - watch.elapsed + const Duration(seconds: 2);
    expect((whiteAfterMove - expected).abs(), lessThan(slack));
    expect(whiteAfterMove, greaterThan(const Duration(seconds: 10)));
    expect(clock.runningSide, Side.black);
    await _wait(300);
    expect(clock.remaining(Side.white), whiteAfterMove); // frozen
    expect(clock.remaining(Side.black), lessThan(const Duration(seconds: 10)));
    clock.dispose();
  });

  test('no increment for a move made while that clock was not running', () {
    final clock = ChessClock(
      _tc(const Duration(seconds: 10), const Duration(seconds: 2)),
    );
    // White's first move: clocks have not started yet.
    clock.onMoveMade(Side.white, Side.black);
    expect(clock.remaining(Side.white), const Duration(seconds: 10));
    expect(clock.runningSide, Side.black);
    clock.dispose();
  });

  test('flags the side that runs out of time, exactly once', () async {
    final flagged = <Side>[];
    final clock = ChessClock(
      _tc(const Duration(milliseconds: 250)),
      onFlag: flagged.add,
    );
    clock.start(Side.black);
    await _wait(700);
    expect(flagged, [Side.black]);
    expect(clock.remaining(Side.black), Duration.zero);
    expect(clock.runningSide, isNull);
    clock.dispose();
  });

  test('pause freezes and reset restores both sides', () async {
    final clock = ChessClock(_tc(const Duration(seconds: 5)));
    clock.start(Side.white);
    await _wait(200);
    clock.pause();
    final frozen = clock.remaining(Side.white);
    await _wait(200);
    expect(clock.remaining(Side.white), frozen);
    clock.reset();
    expect(clock.remaining(Side.white), const Duration(seconds: 5));
    expect(clock.remaining(Side.black), const Duration(seconds: 5));
    clock.dispose();
  });

  test('untimed games never run', () async {
    final clock = ChessClock(TimeControl.untimed);
    clock.start(Side.white);
    expect(clock.runningSide, isNull);
    clock.dispose();
  });
}
