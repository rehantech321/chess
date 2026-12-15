import 'dart:math' as math;

import 'package:dartchess/dartchess.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../../../core/utilities/duration_formatter.dart';
import '../chess_clock.dart';
import 'captured_pieces_bar.dart';

/// Colours of the game screen: dark slate panels with gold accents.
abstract final class Slate {
  static const Color bgTop = Color(0xFF1D2027);
  static const Color bgBottom = Color(0xFF111317);
  static const Color panel = Color(0xFF22252C);
  static const Color pill = Color(0xFF16181D);
  static const Color text = Colors.white;
  static const Color muted = Color(0xFF8E939C);
  static const Color gold = Color(0xFFE9A93A);
  static const Color goldLight = Color(0xFFF6CF72);
  static const Color danger = Color(0xFFFF6B5E);

  static const LinearGradient background = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [bgTop, bgBottom],
  );
}

/// Round dark button used in the header.
class SlateRoundButton extends StatelessWidget {
  const SlateRoundButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.iconColor = Slate.text,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Slate.panel,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox(
            width: 50,
            height: 50,
            child: Icon(icon, color: iconColor, size: 26),
          ),
        ),
      ),
    );
  }
}

/// Avatar in a gold ring: a robot for the computer, a person otherwise.
class PlayerAvatar extends StatelessWidget {
  const PlayerAvatar({super.key, required this.isComputer, this.size = 68});

  final bool isComputer;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(3),
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Slate.goldLight, Slate.gold, Color(0xFFB0721A)],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black54,
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isComputer
                ? const [Color(0xFF3B4250), Color(0xFF1B1F26)]
                : const [Color(0xFF4A4E57), Color(0xFF262930)],
          ),
        ),
        child: ClipOval(
          child: isComputer
              ? Icon(
                  Icons.smart_toy_rounded,
                  size: size * 0.56,
                  color: const Color(0xFFE6EAF0),
                )
              : Align(
                  alignment: const Alignment(0, 1.25),
                  child: Icon(
                    Icons.person_rounded,
                    size: size * 0.86,
                    color: const Color(0xFFF1E6D2),
                  ),
                ),
        ),
      ),
    );
  }
}

/// Player card: avatar overlapping a dark bar with the name and clock.
class PlayerCard extends StatelessWidget {
  const PlayerCard({
    super.key,
    required this.name,
    required this.side,
    required this.isComputer,
    required this.isActiveTurn,
    required this.isThinking,
    required this.clock,
    required this.capturedPieces,
    required this.advantage,
  });

  final String name;
  final Side side;
  final bool isComputer;
  final bool isActiveTurn;
  final bool isThinking;
  final ChessClock clock;
  final List<Piece> capturedPieces;
  final int advantage;

  static const double _avatar = 68;

  @override
  Widget build(BuildContext context) {
    final hasCaptures = capturedPieces.isNotEmpty || advantage > 0;

    return SizedBox(
      width: double.infinity,
      height: _avatar + 4,
      child: Stack(
        alignment: Alignment.centerLeft,
        children: [
          Positioned(
            left: _avatar / 2,
            right: 0,
            child: Container(
              height: 62,
              padding: const EdgeInsets.only(left: _avatar / 2 + 14, right: 8),
              decoration: BoxDecoration(
                color: Slate.panel,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                name,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Slate.text,
                                  fontSize: 19,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            if (isThinking) ...[
                              const SizedBox(width: 10),
                              const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Slate.gold,
                                ),
                              ),
                            ],
                          ],
                        ),
                        if (hasCaptures)
                          CapturedPiecesBar(
                            capturedPieces: capturedPieces,
                            advantage: advantage,
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ClockPill(clock: clock, side: side, active: isActiveTurn),
                ],
              ),
            ),
          ),
          PlayerAvatar(isComputer: isComputer, size: _avatar),
        ],
      ),
    );
  }
}

/// Dark pill with a gold clock icon; outlined in gold while it is running.
class ClockPill extends StatelessWidget {
  const ClockPill({
    super.key,
    required this.clock,
    required this.side,
    required this.active,
  });

  final ChessClock clock;
  final Side side;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: Slate.pill,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: active ? Slate.gold : Colors.transparent,
          width: 1.5,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.schedule_rounded, size: 22, color: Slate.gold),
          const SizedBox(width: 8),
          // Only this text repaints on each tick.
          ListenableBuilder(
            listenable: clock,
            builder: (context, _) {
              final left = clock.remaining(side);
              final low =
                  !clock.isUntimed && left < const Duration(seconds: 10);
              return Text(
                clock.isUntimed ? '∞' : DurationFormatter.formatClock(left),
                style: TextStyle(
                  color: low ? Slate.danger : Slate.text,
                  fontWeight: FontWeight.w700,
                  fontSize: 19,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Square-ish dark tile button for the bottom controls.
class ControlTile extends StatelessWidget {
  const ControlTile({
    super.key,
    required this.tooltip,
    required this.onPressed,
    this.icon,
    this.child,
  });

  final String tooltip;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final color = enabled ? Slate.text : Slate.text.withValues(alpha: 0.3);
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Slate.panel,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox(
            height: 68,
            child: Center(
              child: IconTheme(
                data: IconThemeData(color: color, size: 32),
                child: child ?? Icon(icon),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Full-screen loading screen shown while the 3D board loads: just a
/// percentage.
///
/// [progress] reports real loading stages (0..1). Between stages the counter
/// keeps creeping forward so it never looks stuck, but it never passes the
/// next stage until that stage is reached. When it reaches 100% the overlay
/// fades out and [onFinished] is called.
class BoardLoadingOverlay extends StatefulWidget {
  const BoardLoadingOverlay({
    super.key,
    required this.progress,
    required this.onFinished,
  });

  final ValueListenable<double> progress;
  final VoidCallback onFinished;

  @override
  State<BoardLoadingOverlay> createState() => _BoardLoadingOverlayState();
}

class _BoardLoadingOverlayState extends State<BoardLoadingOverlay>
    with TickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_onTick);
  late final AnimationController _fade = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
    value: 1,
  );
  Duration _last = Duration.zero;
  double _shown = 0;
  bool _finishing = false;

  @override
  void initState() {
    super.initState();
    _ticker.start();
  }

  void _onTick(Duration elapsed) {
    final dt = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    final target = widget.progress.value.clamp(0.0, 1.0);
    // Creep toward just below the next stage while waiting on it.
    final cap = target >= 1 ? 1.0 : math.min(target + 0.22, 0.97);
    final speed = target >= 1 ? 4.0 : (_shown < target ? 3.0 : 0.35);
    final next = _shown + (cap - _shown) * math.min(1.0, speed * dt);
    final value = target >= 1 && cap - next < 0.004 ? 1.0 : next;
    if (value != _shown) setState(() => _shown = value);
    if (_shown >= 1 && !_finishing) {
      _finishing = true;
      _ticker.stop();
      Future<void>.delayed(const Duration(milliseconds: 150), () async {
        if (!mounted) return;
        await _fade.reverse();
        if (mounted) widget.onFinished();
      });
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final percent = (_shown * 100).floor();
    return FadeTransition(
      opacity: _fade,
      child: Material(
        type: MaterialType.transparency,
        child: AbsorbPointer(
          child: DecoratedBox(
            decoration: const BoxDecoration(gradient: Slate.background),
            // Only the percentage, nothing else.
            child: Center(
              child: Text(
                '$percent%',
                style: const TextStyle(
                  color: Slate.gold,
                  fontSize: 56,
                  fontWeight: FontWeight.w800,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
