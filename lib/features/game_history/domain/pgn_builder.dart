import 'package:dartchess/dartchess.dart';

import '../../gameplay/domain/game_state.dart';

/// PGN result token for a finished game: `1-0`, `0-1`, `1/2-1/2`, or `*`.
String pgnResult(GameState state) {
  if (!state.isGameOver) return '*';
  return switch (state.winner) {
    Side.white => '1-0',
    Side.black => '0-1',
    null => '1/2-1/2',
  };
}

/// Builds a standard PGN string (headers + numbered SAN movetext) that any
/// chess app or site can import.
String buildPgn(
  GameState state, {
  required DateTime date,
  required String white,
  required String black,
}) {
  String two(int n) => n.toString().padLeft(2, '0');
  String esc(String s) => s.replaceAll(r'\', r'\\').replaceAll('"', r'\"');
  final result = pgnResult(state);

  final headers = <String, String>{
    'Event': 'Casual game',
    'Site': 'Offline Chess',
    'Date': '${date.year}.${two(date.month)}.${two(date.day)}',
    'White': white,
    'Black': black,
    'Result': result,
    'Termination': state.termination.name,
  };

  final buffer = StringBuffer();
  headers.forEach((k, v) => buffer.writeln('[$k "${esc(v)}"]'));
  buffer.writeln();

  final tokens = <String>[];
  for (var i = 0; i < state.moveHistory.length; i++) {
    if (i.isEven) tokens.add('${i ~/ 2 + 1}.');
    tokens.add(state.moveHistory[i].san);
  }
  tokens.add(result);
  buffer.write(tokens.join(' '));
  return buffer.toString();
}

/// Replays the main line of [pgn]: returns every position (starting with the
/// initial one) and the moves between them.
({List<Position> positions, List<NormalMove> moves, List<String> sans})
replayPgn(String pgn) {
  final game = PgnGame.parsePgn(pgn);
  Position position = Chess.initial;
  final positions = <Position>[position];
  final moves = <NormalMove>[];
  final sans = <String>[];
  for (final node in game.moves.mainline()) {
    final move = position.parseSan(node.san);
    if (move is! NormalMove) break;
    position = position.play(move);
    positions.add(position);
    moves.add(move);
    sans.add(node.san);
  }
  return (positions: positions, moves: moves, sans: sans);
}
