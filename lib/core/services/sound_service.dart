import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import '../constants/app_constants.dart';

/// Game sound effects.
enum GameSound { move, capture, check, checkmate, gameStart, gameEnd }

/// Plays short game sound effects.
///
/// One player per sound is preloaded so effects start immediately. Sounds mix
/// with other audio (they never pause the user's music), and playback errors
/// are swallowed: a missing sound must never break a game.
class SoundService {
  final Map<GameSound, AudioPlayer> _players = {};
  Future<void>? _loading;

  static String _asset(GameSound sound) => switch (sound) {
    GameSound.move => AppConstants.soundMove,
    GameSound.capture => AppConstants.soundCapture,
    GameSound.check => AppConstants.soundCheck,
    GameSound.checkmate => AppConstants.soundCheckmate,
    GameSound.gameStart => AppConstants.soundGameStart,
    GameSound.gameEnd => AppConstants.soundGameEnd,
  };

  /// Preloads every sound. Safe to call more than once.
  Future<void> load() => _loading ??= _load();

  Future<void> _load() async {
    final context = AudioContextConfig(
      focus: AudioContextConfigFocus.mixWithOthers,
    ).build();
    for (final sound in GameSound.values) {
      try {
        final player = AudioPlayer(playerId: 'sfx_${sound.name}');
        await player.setAudioContext(context);
        await player.setReleaseMode(ReleaseMode.stop);
        await player.setSource(AssetSource(_asset(sound)));
        _players[sound] = player;
      } catch (e) {
        debugPrint('SoundService: could not load ${sound.name}: $e');
      }
    }
  }

  /// Plays [sound] from the start, interrupting it if it is already playing.
  Future<void> play(GameSound sound) async {
    await load();
    final player = _players[sound];
    if (player == null) return;
    try {
      await player.stop();
      await player.resume();
    } catch (e) {
      debugPrint('SoundService: could not play ${sound.name}: $e');
    }
  }

  Future<void> dispose() async {
    for (final player in _players.values) {
      await player.dispose();
    }
    _players.clear();
  }
}
