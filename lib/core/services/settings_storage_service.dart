import 'package:shared_preferences/shared_preferences.dart';

import '../../shared/models/app_settings.dart';
import '../../shared/models/board_style.dart';
import '../constants/app_constants.dart';

/// Persists lightweight user preferences in [SharedPreferences].
class SettingsStorageService {
  const SettingsStorageService(this._preferences);

  final SharedPreferences _preferences;

  AppSettings loadSettings() {
    return AppSettings(
      soundEnabled:
          _preferences.getBool(AppConstants.prefSoundEnabled) ?? true,
      animationsEnabled:
          _preferences.getBool(AppConstants.prefAnimationsEnabled) ?? true,
      autoFlipBoard:
          _preferences.getBool(AppConstants.prefAutoFlipBoard) ?? false,
      showLegalMoves:
          _preferences.getBool(AppConstants.prefShowLegalMoves) ?? true,
      showCoordinates:
          _preferences.getBool(AppConstants.prefShowCoordinates) ?? true,
      use3DBoard:
          _preferences.getBool(AppConstants.prefUse3DBoard) ?? true,
      boardStyle: BoardStyle.fromName(
        _preferences.getString(AppConstants.prefBoardStyle),
      ),
    );
  }

  Future<void> saveSettings(AppSettings settings) async {
    await Future.wait([
      _preferences.setBool(
        AppConstants.prefSoundEnabled,
        settings.soundEnabled,
      ),
      _preferences.setBool(
        AppConstants.prefAnimationsEnabled,
        settings.animationsEnabled,
      ),
      _preferences.setBool(
        AppConstants.prefAutoFlipBoard,
        settings.autoFlipBoard,
      ),
      _preferences.setBool(
        AppConstants.prefShowLegalMoves,
        settings.showLegalMoves,
      ),
      _preferences.setBool(
        AppConstants.prefShowCoordinates,
        settings.showCoordinates,
      ),
      _preferences.setBool(
        AppConstants.prefUse3DBoard,
        settings.use3DBoard,
      ),
      _preferences.setString(
        AppConstants.prefBoardStyle,
        settings.boardStyle.name,
      ),
    ]);
  }
}
