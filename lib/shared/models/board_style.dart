/// Look of the chessboard, chosen in Settings. Applies to both the 3D board
/// (texture and finish) and the 2D board (square and frame colours).
enum BoardStyle {
  walnut('Walnut'),
  marble('Marble'),
  tournament('Tournament'),
  midnight('Midnight');

  const BoardStyle(this.label);

  final String label;

  /// Board texture under `assets/models/textures/` (without `.jpg`).
  String get textureName => 'board_diff_$name';

  /// Parses a stored value, falling back to [walnut].
  static BoardStyle fromName(String? value) {
    for (final style in values) {
      if (style.name == value) return style;
    }
    return walnut;
  }
}
