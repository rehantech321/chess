import 'dart:async';

import 'package:dartchess/dartchess.dart';
import 'package:flutter/foundation.dart';

import '../../../shared/models/time_control.dart';

/// Two-sided chess clock with Fischer increment.
///
/// Elapsed time is measured with a [Stopwatch], so the countdown stays accurate
/// regardless of how often the UI repaints. A periodic tick only drives
/// repaints and flag detection.
class ChessClock extends ChangeNotifier {
  ChessClock(this.timeControl, {this.onFlag}) {
    reset();
  }

  final TimeControl timeControl;

  /// Called once when a side runs out of time.
  final void Function(Side side)? onFlag;

  final Map<Side, Duration> _banked = {};
  final Stopwatch _stopwatch = Stopwatch();
  Timer? _ticker;
  Side? _running;
  bool _flagged = false;

  bool get isUntimed => timeControl.isUntimed;

  /// Side whose clock is currently counting down, if any.
  Side? get runningSide => _running;

  /// Time left for [side], including the in-progress turn.
  Duration remaining(Side side) {
    var left = _banked[side] ?? Duration.zero;
    if (_running == side) left -= _stopwatch.elapsed;
    return left.isNegative ? Duration.zero : left;
  }

  /// Restores both sides to the starting time and stops the clock.
  void reset() {
    _stop();
    _flagged = false;
    final initial = timeControl.initialDuration ?? Duration.zero;
    _banked[Side.white] = initial;
    _banked[Side.black] = initial;
    notifyListeners();
  }

  /// Starts (or switches to) [side]'s clock.
  void start(Side side) {
    if (isUntimed || _flagged) return;
    _bankRunning();
    _running = side;
    _stopwatch
      ..reset()
      ..start();
    _ticker ??= Timer.periodic(
      const Duration(milliseconds: 100),
      (_) => _tick(),
    );
    notifyListeners();
  }

  /// Called after [mover] completes a move: credits the increment (only if
  /// [mover]'s clock was actually running) and starts [next]'s clock.
  void onMoveMade(Side mover, Side next) {
    if (isUntimed || _flagged) return;
    final moverWasRunning = _running == mover;
    _bankRunning();
    if (moverWasRunning) {
      _banked[mover] = _banked[mover]! + timeControl.increment;
    }
    start(next);
  }

  /// Freezes both clocks, keeping the remaining times.
  void pause() {
    if (_running == null) return;
    _stop();
    notifyListeners();
  }

  void _bankRunning() {
    final side = _running;
    if (side == null) return;
    _banked[side] = remaining(side);
    _stopwatch
      ..stop()
      ..reset();
  }

  void _stop() {
    _bankRunning();
    _running = null;
    _ticker?.cancel();
    _ticker = null;
  }

  void _tick() {
    final side = _running;
    if (side == null) return;
    if (remaining(side) == Duration.zero) {
      _flagged = true;
      _stop();
      notifyListeners();
      onFlag?.call(side);
      return;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _stopwatch.stop();
    super.dispose();
  }
}
