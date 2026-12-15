import 'dart:math';

import 'package:dartchess/dartchess.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme.dart';
import '../../../../shared/models/ai_difficulty.dart';
import '../../../../shared/models/game_config.dart';
import '../../../../shared/models/game_mode.dart';
import '../../../../shared/models/time_control.dart';

/// Modal bottom sheet for configuring a new Computer or 2-Player match.
class GameSetupSheet extends StatefulWidget {
  const GameSetupSheet({
    super.key,
    required this.mode,
    required this.initialAutoFlip,
    required this.initialUse3D,
  });

  final GameMode mode;
  final bool initialAutoFlip;
  final bool initialUse3D;

  /// Returns the match config and whether to show the 3D board.
  static Future<({GameConfig config, bool use3D})?> show(
    BuildContext context, {
    required GameMode mode,
    required bool initialAutoFlip,
    required bool initialUse3D,
  }) {
    return showModalBottomSheet<({GameConfig config, bool use3D})>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surfaceDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => GameSetupSheet(
        mode: mode,
        initialAutoFlip: initialAutoFlip,
        initialUse3D: initialUse3D,
      ),
    );
  }

  @override
  State<GameSetupSheet> createState() => _GameSetupSheetState();
}

class _GameSetupSheetState extends State<GameSetupSheet> {
  PlayerColorChoice _colorChoice = PlayerColorChoice.white;
  AiDifficulty _difficulty = AiDifficulty.medium;
  TimeControl _timeControl = TimeControl.rapid10;
  late bool _autoFlipBoard = widget.initialAutoFlip;
  late bool _use3D = widget.initialUse3D;

  bool get _isVsComputer => widget.mode == GameMode.vsComputer;

  void _startMatch() {
    final resolvedSide = switch (_colorChoice) {
      PlayerColorChoice.white => Side.white,
      PlayerColorChoice.black => Side.black,
      PlayerColorChoice.random =>
        Random().nextBool() ? Side.white : Side.black,
    };

    Navigator.of(context).pop((
      config: GameConfig(
        mode: widget.mode,
        playerSide: _isVsComputer ? resolvedSide : Side.white,
        difficulty: _difficulty,
        timeControl: _timeControl,
        autoFlipBoard: _isVsComputer ? false : _autoFlipBoard,
      ),
      use3D: _use3D,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          12,
          20,
          20 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppTheme.dividerColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                widget.mode.label,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 20),
              const _SectionLabel('Board'),
              const SizedBox(height: 8),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(
                    value: true,
                    label: Text('3D'),
                    icon: Icon(Icons.view_in_ar_rounded),
                  ),
                  ButtonSegment(
                    value: false,
                    label: Text('2D'),
                    icon: Icon(Icons.grid_on_rounded),
                  ),
                ],
                selected: {_use3D},
                onSelectionChanged: (selection) {
                  setState(() => _use3D = selection.first);
                },
              ),
              const SizedBox(height: 18),
              if (_isVsComputer) ...[
                const _SectionLabel('Play As'),
                const SizedBox(height: 8),
                SegmentedButton<PlayerColorChoice>(
                  segments: PlayerColorChoice.values
                      .map(
                        (choice) => ButtonSegment<PlayerColorChoice>(
                          value: choice,
                          label: Text(choice.label),
                        ),
                      )
                      .toList(),
                  selected: {_colorChoice},
                  onSelectionChanged: (selection) {
                    setState(() => _colorChoice = selection.first);
                  },
                ),
                const SizedBox(height: 18),
                const _SectionLabel('AI Difficulty'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: AiDifficulty.values.map((level) {
                    final selected = _difficulty == level;
                    return ChoiceChip(
                      label: Text(level.label),
                      selected: selected,
                      selectedColor: AppTheme.goldAccent.withValues(alpha: 0.24),
                      side: BorderSide(
                        color: selected
                            ? AppTheme.goldAccent
                            : AppTheme.dividerColor,
                      ),
                      onSelected: (_) => setState(() => _difficulty = level),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),
              ],
              const _SectionLabel('Time Control'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: TimeControl.presets.map((preset) {
                  final selected = _timeControl == preset;
                  return ChoiceChip(
                    label: Text('${preset.label} • ${preset.subtitle}'),
                    selected: selected,
                    selectedColor: AppTheme.goldAccent.withValues(alpha: 0.24),
                    side: BorderSide(
                      color: selected
                          ? AppTheme.goldAccent
                          : AppTheme.dividerColor,
                    ),
                    onSelected: (_) => setState(() => _timeControl = preset),
                  );
                }).toList(),
              ),
              if (!_isVsComputer) ...[
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Rotate Board After Move'),
                  value: _autoFlipBoard,
                  onChanged: (value) => setState(() => _autoFlipBoard = value),
                ),
              ],
              const SizedBox(height: 22),
              ElevatedButton.icon(
                onPressed: _startMatch,
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('Start Match'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: AppTheme.woodLight,
        fontSize: 13,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.4,
      ),
    );
  }
}
