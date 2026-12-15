import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/constants/app_constants.dart';
import '../../../shared/models/board_style.dart';
import '../../chessboard/domain/board_theme.dart';
import '../../../shared/widgets/app_scaffold.dart';
import 'settings_provider.dart';

/// User preferences screen persisted locally via SharedPreferences.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);

    return AppScaffold(
      title: 'Settings',
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _SettingsGroup(
            title: 'Audio & Motion',
            children: [
              SwitchListTile(
                title: const Text('Sound Effects'),
                value: settings.soundEnabled,
                onChanged: notifier.toggleSound,
              ),
              const Divider(height: 1),
              SwitchListTile(
                title: const Text('Piece & UI Animations'),
                value: settings.animationsEnabled,
                onChanged: notifier.toggleAnimations,
              ),
            ],
          ),
          const SizedBox(height: 16),
          _SettingsGroup(
            title: 'Board Style',
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    for (final style in BoardStyle.values) ...[
                      if (style != BoardStyle.values.first)
                        const SizedBox(width: 10),
                      Expanded(
                        child: _BoardStyleSwatch(
                          style: style,
                          selected: settings.boardStyle == style,
                          onTap: () => notifier.setBoardStyle(style),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _SettingsGroup(
            title: 'Board & Gameplay',
            children: [
              SwitchListTile(
                title: const Text('3D Board'),
                value: settings.use3DBoard,
                onChanged: notifier.toggleUse3DBoard,
              ),
              const Divider(height: 1),
              SwitchListTile(
                title: const Text('Show Legal Move Indicators'),
                value: settings.showLegalMoves,
                onChanged: notifier.toggleShowLegalMoves,
              ),
              const Divider(height: 1),
              SwitchListTile(
                title: const Text('Show Board Coordinates'),
                value: settings.showCoordinates,
                onChanged: notifier.toggleShowCoordinates,
              ),
              const Divider(height: 1),
              SwitchListTile(
                title: const Text('Auto-Flip Board (2 Players)'),
                value: settings.autoFlipBoard,
                onChanged: notifier.toggleAutoFlipBoard,
              ),
            ],
          ),
          const SizedBox(height: 16),
          _SettingsGroup(
            title: 'About',
            children: [
              ListTile(
                title: const Text(AppConstants.appName),
                subtitle: const Text(
                  'Version ${AppConstants.appVersion} • Rules by dartchess • AI by Stockfish (GPL-3.0)',
                ),
                trailing: const Icon(
                  Icons.info_outline_rounded,
                  color: AppTheme.woodLight,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Selectable preview of a board style: a small framed checkerboard in its
/// colours, with its name. The selected one has a gold ring and a check.
class _BoardStyleSwatch extends StatelessWidget {
  const _BoardStyleSwatch({
    required this.style,
    required this.selected,
    required this.onTap,
  });

  final BoardStyle style;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = BoardTheme.forStyle(style);
    return Semantics(
      button: true,
      selected: selected,
      label: '${style.label} board',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: selected ? AppTheme.goldAccent : Colors.transparent,
                    width: 2.5,
                  ),
                ),
                child: AspectRatio(
                  aspectRatio: 1,
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: theme.frameColor,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(3),
                          child: Column(
                            children: [
                              for (var r = 0; r < 4; r++)
                                Expanded(
                                  child: Row(
                                    children: [
                                      for (var c = 0; c < 4; c++)
                                        Expanded(
                                          child: ColoredBox(
                                            color: (r + c).isEven
                                                ? theme.lightSquare
                                                : theme.darkSquare,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (selected)
                          const Align(
                            alignment: Alignment.topRight,
                            child: CircleAvatar(
                              radius: 10,
                              backgroundColor: AppTheme.goldAccent,
                              child: Icon(
                                Icons.check_rounded,
                                size: 15,
                                color: AppTheme.backgroundDark,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  style.label,
                  style: TextStyle(
                    color: selected
                        ? AppTheme.goldAccent
                        : AppTheme.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({
    required this.title,
    required this.children,
  });

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            title,
            style: const TextStyle(
              color: AppTheme.woodLight,
              fontSize: 13,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
            ),
          ),
        ),
        Card(
          child: Column(
            children: children,
          ),
        ),
      ],
    );
  }
}
