import 'package:flutter/material.dart';

/// Gold-and-dark-lacquer building blocks for the premium game screen.
abstract final class Lux {
  static const Color goldDeep = Color(0xFFA65F10);
  static const Color gold = Color(0xFFEA9D27);
  static const Color goldBright = Color(0xFFFEE57D);
  static const Color goldText = Color(0xFFF5C451);
  static const Color cream = Color(0xFFF3E6D0);
  static const Color creamMuted = Color(0xFFE2D3BC);
  static const Color panelTop = Color(0xFF2A2E36);
  static const Color panelBottom = Color(0xFF16181D);
  static const Color activeGreen = Color(0xFF79D200);

  static const LinearGradient goldBorder = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [goldDeep, goldBright, gold, goldDeep, goldBright],
    stops: [0.0, 0.25, 0.5, 0.75, 1.0],
  );

  static const LinearGradient goldFace = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [goldBright, gold, goldDeep],
  );

  static const LinearGradient panelFill = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [panelTop, panelBottom],
  );

  static const String serif = 'PlayfairDisplay';
}

/// Dark lacquered panel with a gradient gold rim.
class GoldFramedPanel extends StatelessWidget {
  const GoldFramedPanel({
    super.key,
    required this.child,
    this.radius = 30,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    this.borderWidth = 1.6,
    this.glow = false,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;
  final double borderWidth;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: Lux.goldBorder,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.55),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
          if (glow)
            BoxShadow(color: Lux.gold.withValues(alpha: 0.35), blurRadius: 14),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(borderWidth),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: Lux.panelFill,
            borderRadius: BorderRadius.circular(radius - borderWidth),
          ),
          child: Stack(
            children: [
              // Soft gloss along the top edge.
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: 14,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(radius - borderWidth),
                      ),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.white.withValues(alpha: 0.07),
                          Colors.white.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Padding(padding: padding, child: child),
            ],
          ),
        ),
      ),
    );
  }
}

/// Round (or rounded-square) dark button with a gold ring.
class GoldIconButton extends StatelessWidget {
  const GoldIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.size = 46,
    this.square = false,
    this.iconColor = Lux.cream,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final double size;
  final bool square;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    final radius = square ? BorderRadius.circular(size * 0.28) : null;
    final shape = square ? BoxShape.rectangle : BoxShape.circle;
    final button = Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(1.8),
      decoration: BoxDecoration(
        shape: shape,
        borderRadius: radius,
        gradient: Lux.goldBorder,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.6),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        shape: square
            ? RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(size * 0.28 - 1.8),
              )
            : const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(
            shape: shape,
            borderRadius: square
                ? BorderRadius.circular(size * 0.28 - 1.8)
                : null,
            gradient: Lux.panelFill,
          ),
          child: InkWell(
            onTap: onPressed,
            child: Center(
              child: Icon(
                icon,
                size: size * 0.52,
                color: onPressed == null
                    ? iconColor.withValues(alpha: 0.35)
                    : iconColor,
              ),
            ),
          ),
        ),
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip, child: button);
  }
}

/// Gold crown drawn with a vertical metallic gradient.
class GoldCrown extends StatelessWidget {
  const GoldCrown({super.key, this.size = 34});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size * 1.35,
      height: size,
      child: CustomPaint(painter: _CrownPainter()),
    );
  }
}

class _CrownPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final shader = Lux.goldFace.createShader(Offset.zero & s);
    final fill = Paint()..shader = shader;
    final edge = Paint()
      ..color = const Color(0xFF7A4508)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.025;

    final crown = Path()
      ..moveTo(w * 0.10, h * 0.74)
      ..lineTo(w * 0.04, h * 0.28)
      ..lineTo(w * 0.30, h * 0.52)
      ..lineTo(w * 0.50, h * 0.12)
      ..lineTo(w * 0.70, h * 0.52)
      ..lineTo(w * 0.96, h * 0.28)
      ..lineTo(w * 0.90, h * 0.74)
      ..close();
    canvas.drawPath(crown, fill);
    canvas.drawPath(crown, edge);

    final band = RRect.fromLTRBR(
      w * 0.09,
      h * 0.76,
      w * 0.91,
      h * 0.94,
      Radius.circular(h * 0.05),
    );
    canvas.drawRRect(band, fill);
    canvas.drawRRect(band, edge);

    for (final x in [0.04, 0.50, 0.96]) {
      final y = x == 0.50 ? 0.10 : 0.26;
      canvas.drawCircle(Offset(w * x, h * y), w * 0.055, fill);
      canvas.drawCircle(Offset(w * x, h * y), w * 0.055, edge);
    }
    final jewel = Paint()..color = const Color(0xFFB3261E);
    canvas.drawCircle(Offset(w * 0.50, h * 0.85), w * 0.04, jewel);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Gold-gradient serif title with a crown and an ornamental divider beneath.
class GoldTitle extends StatelessWidget {
  const GoldTitle(this.text, {super.key, this.fontSize = 25});

  final String text;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              GoldCrown(size: fontSize * 1.15),
              const SizedBox(width: 10),
              ShaderMask(
                shaderCallback: (r) => Lux.goldFace.createShader(r),
                child: Text(
                  text,
                  style: TextStyle(
                    fontFamily: Lux.serif,
                    fontVariations: const [FontVariation('wght', 800)],
                    fontSize: fontSize,
                    color: Colors.white,
                    height: 1.1,
                    shadows: const [
                      Shadow(
                        color: Colors.black87,
                        blurRadius: 4,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        const _OrnamentDivider(),
      ],
    );
  }
}

class _OrnamentDivider extends StatelessWidget {
  const _OrnamentDivider();

  @override
  Widget build(BuildContext context) {
    Widget line(bool reverse) => Expanded(
      child: Container(
        height: 1.4,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: reverse
                ? [Lux.gold, Lux.gold.withValues(alpha: 0)]
                : [Lux.gold.withValues(alpha: 0), Lux.gold],
          ),
        ),
      ),
    );
    return SizedBox(
      width: 260,
      height: 14,
      child: Row(
        children: [
          line(false),
          const SizedBox(width: 6),
          Transform.rotate(
            angle: 0.785398,
            child: Container(
              width: 9,
              height: 9,
              decoration: const BoxDecoration(gradient: Lux.goldFace),
            ),
          ),
          const SizedBox(width: 6),
          line(true),
        ],
      ),
    );
  }
}

/// Thin vertical gold separator used between controls.
class GoldVerticalDivider extends StatelessWidget {
  const GoldVerticalDivider({super.key, this.height = 30});

  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1.2,
      height: height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Lux.gold.withValues(alpha: 0),
            Lux.gold,
            Lux.gold.withValues(alpha: 0),
          ],
        ),
      ),
    );
  }
}
