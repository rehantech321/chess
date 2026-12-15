import 'package:flutter/material.dart';

import '../../../shared/models/board_style.dart';

/// Defines the wooden square and highlight colors for the chessboard.
@immutable
class BoardTheme {
  const BoardTheme({
    required this.name,
    required this.lightSquare,
    required this.darkSquare,
    required this.selectedSquare,
    required this.lastMoveLight,
    required this.lastMoveDark,
    required this.legalMoveIndicator,
    required this.checkHighlight,
    required this.frameColor,
  });

  final String name;
  final Color lightSquare;
  final Color darkSquare;
  final Color selectedSquare;
  final Color lastMoveLight;
  final Color lastMoveDark;
  final Color legalMoveIndicator;
  final Color checkHighlight;
  final Color frameColor;

  /// 2D colours matching each [BoardStyle] of the 3D board.
  static BoardTheme forStyle(BoardStyle style) => switch (style) {
    BoardStyle.walnut => royalWalnut,
    BoardStyle.marble => marble,
    BoardStyle.tournament => tournament,
    BoardStyle.midnight => midnight,
  };

  /// White & grey marble.
  static const BoardTheme marble = BoardTheme(
    name: 'Marble',
    lightSquare: Color(0xFFEDEDEA),
    darkSquare: Color(0xFFA0A5AC),
    selectedSquare: Color(0xFFD4A03E),
    lastMoveLight: Color(0xFFF3E3A8),
    lastMoveDark: Color(0xFFC2B37A),
    legalMoveIndicator: Color(0x992D2118),
    checkHighlight: Color(0xFFD93829),
    frameColor: Color(0xFFD6D6D2),
  );

  /// Cream & green tournament squares in a walnut frame.
  static const BoardTheme tournament = BoardTheme(
    name: 'Tournament',
    lightSquare: Color(0xFFEEEED2),
    darkSquare: Color(0xFF769656),
    selectedSquare: Color(0xFFD4A03E),
    lastMoveLight: Color(0xFFF6F08A),
    lastMoveDark: Color(0xFFBACA44),
    legalMoveIndicator: Color(0x992D2118),
    checkHighlight: Color(0xFFD93829),
    frameColor: Color(0xFF3E271A),
  );

  /// Ivory & slate squares in a black lacquer frame.
  static const BoardTheme midnight = BoardTheme(
    name: 'Midnight',
    lightSquare: Color(0xFFE6DCC8),
    darkSquare: Color(0xFF3B414C),
    selectedSquare: Color(0xFFD4A03E),
    lastMoveLight: Color(0xFFF0D98E),
    lastMoveDark: Color(0xFF8A7440),
    legalMoveIndicator: Color(0x992D2118),
    checkHighlight: Color(0xFFD93829),
    frameColor: Color(0xFF1B1D22),
  );

  /// Classic warm maple & walnut tournament board palette.
  static const BoardTheme royalWalnut = BoardTheme(
    name: 'Royal Walnut',
    lightSquare: Color(0xFFEBD4B0),
    darkSquare: Color(0xFF9C6644),
    selectedSquare: Color(0xFFD4A03E),
    lastMoveLight: Color(0xFFF3D98B),
    lastMoveDark: Color(0xFFB58A48),
    legalMoveIndicator: Color(0x992D2118),
    checkHighlight: Color(0xFFD93829),
    frameColor: Color(0xFF3E271A),
  );
}
