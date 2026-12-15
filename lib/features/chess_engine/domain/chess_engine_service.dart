import '../../../shared/models/ai_difficulty.dart';

/// Engine abstraction so Stockfish FFI can run off the UI thread and be
/// swapped or mocked cleanly in unit/widget tests.
abstract class ChessEngineService {
  Future<void> initialize();

  /// Returns a UCI move string (for example `e2e4` or `e7e8q`) for [fen].
  Future<String?> getBestMove({
    required String fen,
    required AiDifficulty difficulty,
  });

  Future<void> stop();

  Future<void> dispose();
}
