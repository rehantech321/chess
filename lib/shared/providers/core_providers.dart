import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/services/database_service.dart';
import '../../core/services/settings_storage_service.dart';
import '../../features/chess_engine/data/stockfish_engine_service.dart';
import '../../features/chess_engine/domain/chess_engine_service.dart';
import '../../features/game_history/data/game_history_repository.dart';
import '../../features/game_history/domain/game_record.dart';

/// Must be overridden in [ProviderScope] at app startup.
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError(
    'sharedPreferencesProvider must be overridden in ProviderScope.',
  );
});

final settingsStorageServiceProvider = Provider<SettingsStorageService>((ref) {
  return SettingsStorageService(ref.watch(sharedPreferencesProvider));
});

final databaseServiceProvider = Provider<DatabaseService>((ref) {
  final service = DatabaseService();
  ref.onDispose(() {
    service.close();
  });
  return service;
});

final gameHistoryRepositoryProvider = Provider<GameHistoryRepository>((ref) {
  return GameHistoryRepository(ref.watch(databaseServiceProvider));
});

/// Saved games, newest first. Invalidate after saving or deleting.
final gameHistoryProvider = FutureProvider.autoDispose<List<GameRecord>>((ref) {
  return ref.watch(gameHistoryRepositoryProvider).all();
});

final chessEngineServiceProvider = Provider<ChessEngineService>((ref) {
  final engine = StockfishEngineService();
  ref.onDispose(() {
    engine.dispose();
  });
  return engine;
});
