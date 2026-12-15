import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../domain/puzzles.dart';
import 'puzzle_screen.dart';
import 'quiz_progress.dart';

/// Puzzle picker: progress plus numbered tiles for each level.
class QuizScreen extends ConsumerWidget {
  const QuizScreen({super.key});

  void _open(BuildContext context, int index) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => PuzzleScreen(index: index)),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final solved = ref.watch(quizProgressProvider);
    const all = Puzzles.all;
    final solvedCount = all.where((p) => solved.contains(p.id)).length;
    final nextIndex = all.indexWhere((p) => !solved.contains(p.id));

    return AppScaffold(
      title: 'Quiz',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: const LinearGradient(
                colors: [Color(0xFF2C3038), Color(0xFF1E2128)],
              ),
              border: Border.all(
                color: AppTheme.goldAccent.withValues(alpha: 0.55),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.emoji_events_rounded,
                      color: AppTheme.goldAccent,
                      size: 30,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '$solvedCount / ${all.length}',
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: solvedCount / all.length,
                    minHeight: 8,
                    color: AppTheme.goldAccent,
                    backgroundColor: Colors.black26,
                  ),
                ),
                const SizedBox(height: 14),
                ElevatedButton.icon(
                  onPressed: () => _open(context, nextIndex < 0 ? 0 : nextIndex),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: Text(nextIndex < 0 ? 'Play Again' : 'Continue'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          _Level(
            title: 'Mate in 1',
            puzzles: Puzzles.mateInOne,
            offset: 0,
            solved: solved,
            onOpen: (i) => _open(context, i),
          ),
          const SizedBox(height: 22),
          _Level(
            title: 'Mate in 2',
            puzzles: Puzzles.mateInTwo,
            offset: Puzzles.mateInOne.length,
            solved: solved,
            onOpen: (i) => _open(context, i),
          ),
        ],
      ),
    );
  }
}

class _Level extends StatelessWidget {
  const _Level({
    required this.title,
    required this.puzzles,
    required this.offset,
    required this.solved,
    required this.onOpen,
  });

  final String title;
  final List<Puzzle> puzzles;
  final int offset;
  final Set<String> solved;
  final ValueChanged<int> onOpen;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title.toUpperCase(),
          style: const TextStyle(
            color: AppTheme.goldAccent,
            fontSize: 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.1,
          ),
        ),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 64,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
          ),
          itemCount: puzzles.length,
          itemBuilder: (context, i) {
            final done = solved.contains(puzzles[i].id);
            return InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => onOpen(offset + i),
              child: Ink(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  color: done
                      ? AppTheme.goldAccent.withValues(alpha: 0.22)
                      : AppTheme.surfaceDark,
                  border: Border.all(
                    color: done ? AppTheme.goldAccent : AppTheme.dividerColor,
                  ),
                ),
                child: Center(
                  child: done
                      ? const Icon(
                          Icons.check_rounded,
                          color: AppTheme.goldAccent,
                          size: 26,
                        )
                      : Text(
                          '${i + 1}',
                          style: const TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
