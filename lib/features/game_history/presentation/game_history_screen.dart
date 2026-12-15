import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/utilities/duration_formatter.dart';
import '../../../shared/models/game_mode.dart';
import '../../../shared/providers/core_providers.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../domain/game_record.dart';
import 'game_replay_screen.dart';

/// Saved games, newest first. Tap to replay; swipe to delete.
class GameHistoryScreen extends ConsumerWidget {
  const GameHistoryScreen({super.key});

  Future<void> _confirmClear(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surfaceDark,
        title: const Text('Clear all history?'),
        content: const Text('Every saved game will be permanently deleted.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.dangerColor,
              foregroundColor: AppTheme.textPrimary,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete all'),
          ),
        ],
      ),
    );
    if (ok ?? false) {
      await ref.read(gameHistoryRepositoryProvider).clear();
      ref.invalidate(gameHistoryProvider);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final games = ref.watch(gameHistoryProvider);
    final hasGames = games.asData?.value.isNotEmpty ?? false;

    return AppScaffold(
      title: 'Game History',
      actions: [
        if (hasGames)
          IconButton(
            tooltip: 'Clear all',
            icon: const Icon(Icons.delete_sweep_rounded),
            onPressed: () => _confirmClear(context, ref),
          ),
      ],
      body: games.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => _Message(
          icon: Icons.error_outline_rounded,
          title: 'Could not load history',
          body: '$e',
        ),
        data: (list) {
          if (list.isEmpty) {
            return const _Message(
              icon: Icons.history_edu_rounded,
              title: 'No Saved Games Yet',
              body:
                  'Finished games are saved here automatically. Play a game '
                  'to the end and it will appear in this list.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            itemCount: list.length + 1,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              if (i == 0) return _Summary(games: list);
              final record = list[i - 1];
              return Dismissible(
                key: ValueKey('game_${record.id}'),
                direction: DismissDirection.endToStart,
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 24),
                  decoration: BoxDecoration(
                    color: AppTheme.dangerColor.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.delete_rounded, color: Colors.white),
                ),
                confirmDismiss: (_) async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (context) => AlertDialog(
                      backgroundColor: AppTheme.surfaceDark,
                      title: const Text('Delete this game?'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(false),
                          child: const Text('Cancel'),
                        ),
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(true),
                          child: const Text('Delete'),
                        ),
                      ],
                    ),
                  );
                  return ok ?? false;
                },
                onDismissed: (_) async {
                  await ref
                      .read(gameHistoryRepositoryProvider)
                      .delete(record.id!);
                  ref.invalidate(gameHistoryProvider);
                },
                child: _GameTile(
                  record: record,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => GameReplayScreen(record: record),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.games});

  final List<GameRecord> games;

  @override
  Widget build(BuildContext context) {
    final vsAi = games.where((g) => g.gameMode == GameMode.vsComputer);
    final wins = vsAi.where((g) => g.outcomeForPlayer > 0).length;
    final losses = vsAi.where((g) => g.outcomeForPlayer < 0).length;
    final draws = vsAi.where((g) => g.isDraw).length;

    Widget stat(String label, int value, Color color) => Expanded(
      child: Column(
        children: [
          Text(
            '$value',
            style: TextStyle(
              color: color,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        child: Row(
          children: [
            stat('Games', games.length, AppTheme.textPrimary),
            stat('Wins vs AI', wins, AppTheme.successColor),
            stat('Losses', losses, AppTheme.dangerColor),
            stat('Draws', draws, AppTheme.goldAccent),
          ],
        ),
      ),
    );
  }
}

class _GameTile extends StatelessWidget {
  const _GameTile({required this.record, required this.onTap});

  final GameRecord record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final outcome = record.outcomeForPlayer;
    final color = record.isDraw
        ? AppTheme.goldAccent
        : outcome > 0
        ? AppTheme.successColor
        : outcome < 0
        ? AppTheme.dangerColor
        : AppTheme.woodLight;
    final icon = record.isDraw
        ? Icons.handshake_rounded
        : outcome < 0
        ? Icons.sentiment_dissatisfied_rounded
        : Icons.emoji_events_rounded;

    final d = record.playedAt;
    String two(int n) => n.toString().padLeft(2, '0');
    final date =
        '${d.year}-${two(d.month)}-${two(d.day)}  ${two(d.hour)}:${two(d.minute)}';
    final fullMoves = (record.totalMoves + 1) ~/ 2;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: color.withValues(alpha: 0.6)),
                ),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      record.resultLabel,
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${record.terminationLabel} · ${record.gameMode.label}',
                      style: const TextStyle(color: AppTheme.textPrimary),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$date · $fullMoves moves · '
                      '${DurationFormatter.formatElapsed(Duration(seconds: record.durationSeconds))}',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.play_circle_outline_rounded,
                color: AppTheme.goldAccent,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.title, required this.body});

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: AppTheme.goldAccent, size: 48),
            const SizedBox(height: 16),
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(body, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
