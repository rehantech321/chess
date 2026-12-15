import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme.dart';
import '../../shared/widgets/luxury_widgets.dart';
import '../chessboard/presentation/widgets/chess_piece_widget.dart';
import '../home/presentation/home_screen.dart';

/// Animated intro shown at launch.
///
/// Its first frame matches the native Android launch screen exactly (dark
/// background, 160dp logo centred) so the hand-off is seamless. It then fades
/// in the slate backdrop and sweeps a gold shine across the logo
/// while key images are precached. The logo is the only content.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  static const Duration minimumDuration = Duration(milliseconds: 2600);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  static const String _logo = 'assets/images/logo_rounded.png';
  static const double _logoSize = 160;

  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );
  late final AnimationController _shine = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );
  late final AnimationController _glow = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _intro.forward();
    _glow.repeat(reverse: true);
    Future<void>.delayed(const Duration(milliseconds: 500), () {
      if (mounted) _shine.forward();
    });
    _loadThenContinue();
  }

  Future<void> _loadThenContinue() async {
    final precache =
        Future.wait<void>([
              precacheImage(const AssetImage(_logo), context),
              ChessPieceWidget.precacheAll(context),
            ])
            // Never let a slow or failed image load hold the user on the splash.
            .timeout(const Duration(seconds: 4), onTimeout: () => <void>[])
            .catchError((_) => <void>[]);
    await Future.wait<void>([
      precache,
      Future<void>.delayed(SplashScreen.minimumDuration),
    ]);
    if (!mounted) return;
    await Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 650),
        pageBuilder: (_, _, _) => const HomeScreen(),
        transitionsBuilder: (_, animation, _, child) => FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: child,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _intro.dispose();
    _shine.dispose();
    _glow.dispose();
    super.dispose();
  }

  Animation<double> _interval(
    double begin,
    double end, [
    Curve curve = Curves.easeOut,
  ]) => CurvedAnimation(
    parent: _intro,
    curve: Interval(begin, end, curve: curve),
  );

  @override
  Widget build(BuildContext context) {
    final backdrop = _interval(0.0, 0.55);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppTheme.backgroundDark,
        body: Stack(
          fit: StackFit.expand,
          children: [
            // Slate backdrop (the app's theme) with a soft gold glow behind
            // the logo, faded in.
            FadeTransition(
              opacity: backdrop,
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    radius: 0.9,
                    colors: [
                      Color(0xFF2A2E36),
                      AppTheme.backgroundTop,
                      AppTheme.backgroundDark,
                    ],
                    stops: [0.0, 0.45, 1.0],
                  ),
                ),
              ),
            ),

            // Logo: same size and position as the native launch screen.
            Center(
              child: AnimatedBuilder(
                animation: Listenable.merge([_glow, _intro]),
                builder: (context, child) {
                  final pulse = Curves.easeInOut.transform(_glow.value);
                  final settle = Curves.easeOutBack.transform(
                    _interval(0.0, 0.45).value,
                  );
                  return Transform.scale(
                    scale: 1.0 + 0.06 * math.sin(settle * math.pi),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(_logoSize * 0.21),
                        boxShadow: [
                          BoxShadow(
                            color: Lux.gold.withValues(
                              alpha: 0.18 + 0.22 * pulse * _intro.value,
                            ),
                            blurRadius: 30 + 24 * pulse,
                            spreadRadius: 2 + 6 * pulse,
                          ),
                        ],
                      ),
                      child: child,
                    ),
                  );
                },
                child: _ShineSweep(
                  animation: _shine,
                  child: Image.asset(
                    _logo,
                    width: _logoSize,
                    height: _logoSize,
                    filterQuality: FilterQuality.high,
                  ),
                ),
              ),
            ),

          ],
        ),
      ),
    );
  }
}

/// Sweeps a diagonal band of light across [child] as [animation] runs 0→1.
class _ShineSweep extends StatelessWidget {
  const _ShineSweep({required this.animation, required this.child});

  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        final t = Curves.easeInOut.transform(animation.value);
        if (t == 0 || t == 1) return child!;
        final center =
            -0.6 + 2.2 * t; // band travels from off-left to off-right
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (rect) => LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white.withValues(alpha: 0),
              Colors.white.withValues(alpha: 0.38),
              Colors.white.withValues(alpha: 0),
            ],
            stops: [
              (center - 0.15).clamp(0.0, 1.0),
              center.clamp(0.0, 1.0),
              (center + 0.15).clamp(0.0, 1.0),
            ],
          ).createShader(rect),
          child: child,
        );
      },
    );
  }
}
