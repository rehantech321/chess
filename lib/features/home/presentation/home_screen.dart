import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../shared/models/game_config.dart';
import '../../../shared/models/game_mode.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/wooden_action_card.dart';
import '../../settings/presentation/settings_provider.dart';
import 'widgets/game_setup_sheet.dart';

/// Premium dark-wooden Home screen offering game modes, history, and settings.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  Future<void> _openMatchSetup(
    BuildContext context,
    WidgetRef ref,
    GameMode mode,
  ) async {
    final settings = ref.read(settingsProvider);
    final choice = await GameSetupSheet.show(
      context,
      mode: mode,
      initialAutoFlip: settings.autoFlipBoard,
      initialUse3D: settings.use3DBoard,
    );
    if (choice == null || !context.mounted) return;
    if (choice.use3D != settings.use3DBoard) {
      await ref.read(settingsProvider.notifier).toggleUse3DBoard(choice.use3D);
      if (!context.mounted) return;
    }
    await Navigator.of(context).pushNamed(
      AppRoutes.game,
      arguments: choice.config,
    );
  }

  void _openPractice(BuildContext context) {
    Navigator.of(context).pushNamed(
      AppRoutes.game,
      arguments: GameConfig.practice(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);

    return AppScaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 720;

          final primaryPlayCard = WoodenActionCard(
            title: 'Play',
            icon: Icons.memory_rounded,
            isPrimary: true,
            animationsEnabled: settings.animationsEnabled,
            onTap: () => _openMatchSetup(context, ref, GameMode.vsComputer),
          );

          final friendCard = WoodenActionCard(
            title: 'Play with Friend',
            icon: Icons.people_alt_rounded,
            animationsEnabled: settings.animationsEnabled,
            onTap: () => _openMatchSetup(context, ref, GameMode.twoPlayer),
          );

          final practiceCard = WoodenActionCard(
            title: 'Practice',
            icon: Icons.school_rounded,
            animationsEnabled: settings.animationsEnabled,
            onTap: () => _openPractice(context),
          );

          final historyCard = WoodenActionCard(
            title: 'Game History',
            icon: Icons.history_edu_rounded,
            animationsEnabled: settings.animationsEnabled,
            onTap: () => Navigator.of(context).pushNamed(AppRoutes.history),
          );

          final howToPlayCard = WoodenActionCard(
            title: 'How to Play',
            icon: Icons.menu_book_rounded,
            animationsEnabled: settings.animationsEnabled,
            onTap: () => Navigator.of(context).pushNamed(AppRoutes.howToPlay),
          );

          final quizCard = WoodenActionCard(
            title: 'Quiz',
            icon: Icons.extension_rounded,
            animationsEnabled: settings.animationsEnabled,
            onTap: () => Navigator.of(context).pushNamed(AppRoutes.quiz),
          );

          final settingsCard = WoodenActionCard(
            title: 'Settings',
            icon: Icons.tune_rounded,
            animationsEnabled: settings.animationsEnabled,
            onTap: () => Navigator.of(context).pushNamed(AppRoutes.settings),
          );

          if (isWide) {
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1040),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 5,
                        child: primaryPlayCard,
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        flex: 5,
                        child: SingleChildScrollView(
                          child: Column(
                            children: [
                              friendCard,
                              const SizedBox(height: 12),
                              practiceCard,
                              const SizedBox(height: 12),
                              howToPlayCard,
                              const SizedBox(height: 12),
                              quizCard,
                              const SizedBox(height: 12),
                              historyCard,
                              const SizedBox(height: 12),
                              settingsCard,
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            children: [
              const _SectionHeader('Play'),
              const SizedBox(height: 10),
              primaryPlayCard,
              const SizedBox(height: 12),
              friendCard,
              const SizedBox(height: 12),
              practiceCard,
              const SizedBox(height: 22),
              const _SectionHeader('Learn'),
              const SizedBox(height: 10),
              howToPlayCard,
              const SizedBox(height: 12),
              quizCard,
              const SizedBox(height: 22),
              const _SectionHeader('Library & Preferences'),
              const SizedBox(height: 10),
              historyCard,
              const SizedBox(height: 12),
              settingsCard,
            ],
          );
        },
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          color: AppTheme.goldAccent,
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.1,
        ),
      ),
    );
  }
}
