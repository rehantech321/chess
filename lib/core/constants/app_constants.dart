import 'package:dartchess/dartchess.dart';

/// Application-wide constants and asset path helpers.
abstract final class AppConstants {
  static const String appName = 'Crown & Timber Chess';
  static const String appTagline = 'Classic Strategy • Crafted in Wood';
  static const String appVersion = '1.0.0';

  // SharedPreferences keys
  static const String prefSoundEnabled = 'settings_sound_enabled';
  static const String prefAnimationsEnabled = 'settings_animations_enabled';
  static const String prefAutoFlipBoard = 'settings_auto_flip_board';
  static const String prefShowLegalMoves = 'settings_show_legal_moves';
  static const String prefShowCoordinates = 'settings_show_coordinates';
  static const String prefUse3DBoard = 'settings_use_3d_board';
  static const String prefBoardStyle = 'settings_board_style';

  // SQLite database
  static const String databaseName = 'chess_app.db';
  static const int databaseVersion = 1;
  static const String gamesTable = 'games';

  // Sound asset paths (relative to assets/, as audioplayers' AssetSource expects)
  static const String soundMove = 'sounds/move.wav';
  static const String soundCapture = 'sounds/capture.wav';
  static const String soundCheck = 'sounds/check.wav';
  static const String soundCheckmate = 'sounds/checkmate.wav';
  static const String soundGameStart = 'sounds/game_start.wav';
  static const String soundGameEnd = 'sounds/game_end.wav';

  /// Returns the asset path for a custom PNG chess piece.
  static String pieceAssetPath(Side side, Role role) {
    final colorFolder = side == Side.white ? 'white' : 'black';
    final suffix = side == Side.white ? 'light' : 'black';
    final pieceName = switch (role) {
      Role.king => 'king',
      Role.queen => 'queen',
      Role.rook => 'rook',
      Role.bishop => 'bishop',
      Role.knight => 'knight',
      Role.pawn => 'pawn',
    };
    return 'assets/pieces/$colorFolder/$pieceName-$suffix.png';
  }
}
