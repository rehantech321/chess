/// AI difficulty tiers mapped to Stockfish search parameters.
enum AiDifficulty {
  easy(
    label: 'Easy',
    description: 'Relaxed play suitable for beginners',
    skillLevel: 2,
    depth: 3,
    moveTimeMs: 250,
  ),
  medium(
    label: 'Medium',
    description: 'Balanced club-level tactical opponent',
    skillLevel: 8,
    depth: 7,
    moveTimeMs: 600,
  ),
  hard(
    label: 'Hard',
    description: 'Strong positional and tactical calculation',
    skillLevel: 15,
    depth: 12,
    moveTimeMs: 1200,
  ),
  expert(
    label: 'Expert',
    description: 'Maximum engine strength and deep search',
    skillLevel: 20,
    depth: 16,
    moveTimeMs: 2000,
  );

  const AiDifficulty({
    required this.label,
    required this.description,
    required this.skillLevel,
    required this.depth,
    required this.moveTimeMs,
  });

  final String label;
  final String description;
  final int skillLevel;
  final int depth;
  final int moveTimeMs;
}
