import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:stockfish/stockfish.dart';

import '../../../shared/models/ai_difficulty.dart';
import '../domain/chess_engine_service.dart';

/// Stockfish 18 UCI implementation running natively in background isolates.
class StockfishEngineService implements ChessEngineService {
  Stockfish? _engine;
  StreamSubscription<String>? _stdoutSub;
  Future<void>? _initFuture;
  Completer<String?>? _pendingBestMove;
  Completer<void>? _pendingReady;
  Completer<void>? _pendingUciOk;
  bool _disposed = false;

  /// Extracts a UCI move from a `bestmove` output line, or `null` if none.
  @visibleForTesting
  static String? parseBestMoveLine(String line) {
    final trimmed = line.trim();
    if (!trimmed.startsWith('bestmove ')) return null;
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length < 2) return null;
    final move = parts[1];
    if (move.isEmpty || move == '(none)' || move == '0000') {
      return null;
    }
    return move;
  }

  @override
  Future<void> initialize() async {
    if (_disposed) {
      throw StateError('StockfishEngineService has been disposed.');
    }
    if (_engine != null && _engine!.state.value == StockfishState.ready) {
      return;
    }
    if (_initFuture != null) {
      return _initFuture;
    }

    _initFuture = _doInitialize();
    try {
      await _initFuture;
    } finally {
      _initFuture = null;
    }
  }

  Future<void> _doInitialize() async {
    final engine = await stockfishAsync().timeout(
      const Duration(seconds: 10),
    );
    if (_disposed) {
      if (engine.state.value == StockfishState.ready) {
        engine.dispose();
      }
      return;
    }

    _engine = engine;
    _stdoutSub = engine.stdout.listen(_onStdoutLine);

    _pendingUciOk = Completer<void>();
    engine.stdin = 'uci';
    await _pendingUciOk!.future.timeout(
      const Duration(seconds: 5),
      onTimeout: () {},
    );
    _pendingUciOk = null;

    _pendingReady = Completer<void>();
    engine.stdin = 'isready';
    await _pendingReady!.future.timeout(
      const Duration(seconds: 5),
      onTimeout: () {},
    );
    _pendingReady = null;
  }

  void _onStdoutLine(String line) {
    final trimmed = line.trim();
    if (trimmed == 'uciok') {
      _pendingUciOk?.complete();
      return;
    }
    if (trimmed == 'readyok') {
      _pendingReady?.complete();
      return;
    }
    if (trimmed.startsWith('bestmove ')) {
      final move = parseBestMoveLine(trimmed);
      final completer = _pendingBestMove;
      _pendingBestMove = null;
      if (completer != null && !completer.isCompleted) {
        completer.complete(move);
      }
    }
  }

  @override
  Future<String?> getBestMove({
    required String fen,
    required AiDifficulty difficulty,
  }) async {
    await initialize();
    final engine = _engine;
    if (_disposed ||
        engine == null ||
        engine.state.value != StockfishState.ready) {
      return null;
    }

    // Cancel any previous in-flight search cleanly before issuing a new one.
    await stop();

    final completer = Completer<String?>();
    _pendingBestMove = completer;

    engine.stdin = 'setoption name Skill Level value ${difficulty.skillLevel}';
    engine.stdin = 'position fen $fen';
    engine.stdin =
        'go depth ${difficulty.depth} movetime ${difficulty.moveTimeMs}';

    final timeoutMs = difficulty.moveTimeMs + 5000;
    return completer.future.timeout(
      Duration(milliseconds: timeoutMs),
      onTimeout: () {
        if (identical(_pendingBestMove, completer)) {
          _pendingBestMove = null;
        }
        if (engine.state.value == StockfishState.ready) {
          engine.stdin = 'stop';
        }
        return null;
      },
    );
  }

  @override
  Future<void> stop() async {
    final pending = _pendingBestMove;
    _pendingBestMove = null;
    if (pending != null && !pending.isCompleted) {
      pending.complete(null);
    }

    final engine = _engine;
    if (engine != null && engine.state.value == StockfishState.ready) {
      engine.stdin = 'stop';
    }
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    await stop();
    await _stdoutSub?.cancel();
    _stdoutSub = null;

    final engine = _engine;
    _engine = null;
    if (engine != null && engine.state.value == StockfishState.ready) {
      engine.dispose();
    }
  }
}
