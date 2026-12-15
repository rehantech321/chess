import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/models/app_settings.dart';
import '../../../shared/models/board_style.dart';
import '../../../shared/providers/core_providers.dart';

/// Manages user-configurable settings with persistent local storage.
class SettingsNotifier extends Notifier<AppSettings> {
  @override
  AppSettings build() {
    return ref.read(settingsStorageServiceProvider).loadSettings();
  }

  Future<void> toggleSound(bool enabled) async {
    await _update(state.copyWith(soundEnabled: enabled));
  }

  Future<void> toggleAnimations(bool enabled) async {
    await _update(state.copyWith(animationsEnabled: enabled));
  }

  Future<void> toggleAutoFlipBoard(bool enabled) async {
    await _update(state.copyWith(autoFlipBoard: enabled));
  }

  Future<void> toggleShowLegalMoves(bool enabled) async {
    await _update(state.copyWith(showLegalMoves: enabled));
  }

  Future<void> toggleShowCoordinates(bool enabled) async {
    await _update(state.copyWith(showCoordinates: enabled));
  }

  Future<void> toggleUse3DBoard(bool enabled) async {
    await _update(state.copyWith(use3DBoard: enabled));
  }

  Future<void> setBoardStyle(BoardStyle style) async {
    await _update(state.copyWith(boardStyle: style));
  }

  Future<void> _update(AppSettings next) async {
    state = next;
    await ref.read(settingsStorageServiceProvider).saveSettings(next);
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(
  SettingsNotifier.new,
);
