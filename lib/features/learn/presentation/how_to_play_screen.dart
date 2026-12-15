import 'dart:async';

import 'package:dartchess/dartchess.dart';
import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../chessboard/presentation/widgets/chess_board_widget.dart';
import '../../chessboard/presentation/widgets/chess_piece_widget.dart';
import '../domain/lessons.dart';

/// Swipeable visual guide: each page animates a rule on a real board.
class HowToPlayScreen extends StatefulWidget {
  const HowToPlayScreen({super.key});

  @override
  State<HowToPlayScreen> createState() => _HowToPlayScreenState();
}

class _HowToPlayScreenState extends State<HowToPlayScreen> {
  final PageController _pages = PageController();
  int _page = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _go(int page) => _pages.animateToPage(
    page,
    duration: const Duration(milliseconds: 320),
    curve: Curves.easeOutCubic,
  );

  @override
  Widget build(BuildContext context) {
    const lessons = Lessons.all;
    final last = lessons.length - 1;

    return AppScaffold(
      title: 'How to Play',
      body: Column(
        children: [
          Expanded(
            child: PageView.builder(
              controller: _pages,
              itemCount: lessons.length,
              onPageChanged: (p) => setState(() => _page = p),
              itemBuilder: (context, i) =>
                  _LessonPage(lesson: lessons[i], active: i == _page),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
            child: Row(
              children: [
                IconButton.filledTonal(
                  tooltip: 'Previous',
                  onPressed: _page > 0 ? () => _go(_page - 1) : null,
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Expanded(
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 5,
                    runSpacing: 5,
                    children: [
                      for (var i = 0; i < lessons.length; i++)
                        GestureDetector(
                          onTap: () => _go(i),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            width: i == _page ? 18 : 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: i == _page
                                  ? AppTheme.goldAccent
                                  : AppTheme.dividerColor,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: 'Next',
                  onPressed: _page < last ? () => _go(_page + 1) : null,
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LessonPage extends StatelessWidget {
  const _LessonPage({required this.lesson, required this.active});

  final Lesson lesson;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final icon = lesson.icon;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                ChessPieceWidget(piece: icon, size: 44),
                const SizedBox(width: 8),
              ],
              Text(
                lesson.title,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: AppTheme.goldAccent,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            lesson.caption,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 16,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 14),
          Expanded(child: LessonDemoBoard(lesson: lesson, playing: active)),
        ],
      ),
    );
  }
}

/// Loops a lesson's demo: highlights the piece and its moves, then plays it.
class LessonDemoBoard extends StatefulWidget {
  const LessonDemoBoard({
    super.key,
    required this.lesson,
    this.playing = true,
  });

  final Lesson lesson;
  final bool playing;

  @override
  State<LessonDemoBoard> createState() => _LessonDemoBoardState();
}

class _LessonDemoBoardState extends State<LessonDemoBoard> {
  late final List<DemoFrame> _frames = buildDemo(widget.lesson);
  int _index = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.playing) _schedule();
  }

  @override
  void didUpdateWidget(covariant LessonDemoBoard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.playing && !oldWidget.playing) {
      // Restart from the beginning whenever the page comes into view.
      setState(() => _index = 0);
      _schedule();
    } else if (!widget.playing) {
      _timer?.cancel();
    }
  }

  void _schedule() {
    _timer?.cancel();
    _timer = Timer(_frames[_index].hold, () {
      if (!mounted) return;
      setState(() => _index = (_index + 1) % _frames.length);
      _schedule();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final frame = _frames[_index];
    return ChessBoardWidget(
      position: frame.position,
      orientation: Side.white,
      onSquareTap: (_) {},
      interactive: false,
      showCoordinates: false,
      selectedSquare: frame.selected,
      legalDestinations: frame.destinations,
      lastMove: frame.lastMove,
    );
  }
}
