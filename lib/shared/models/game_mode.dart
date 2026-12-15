/// Supported offline gameplay modes.
enum GameMode {
  vsComputer('Player vs Computer'),
  twoPlayer('Two Players'),
  practice('Practice Chess');

  const GameMode(this.label);

  final String label;
}
