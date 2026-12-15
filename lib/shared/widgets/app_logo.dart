import 'package:flutter/material.dart';

import '../../app/theme.dart';

/// Vector-painted wooden and gold crest logo for the application.
class AppLogo extends StatelessWidget {
  const AppLogo({
    super.key,
    this.size = 56,
  });

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.26),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF5A3921),
            Color(0xFF2B1C12),
          ],
        ),
        border: Border.all(
          color: AppTheme.goldAccent.withValues(alpha: 0.65),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.goldAccent.withValues(alpha: 0.16),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: CustomPaint(
        painter: _CrownCrestPainter(),
      ),
    );
  }
}

class _CrownCrestPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Subtle inlaid 2x2 wooden checker motif in the background.
    final lightTile = Paint()
      ..color = AppTheme.woodLight.withValues(alpha: 0.12);
    final tileSize = w * 0.24;
    final left = (w - tileSize * 2) / 2;
    final top = (h - tileSize * 2) / 2;
    canvas.drawRect(Rect.fromLTWH(left, top, tileSize, tileSize), lightTile);
    canvas.drawRect(
      Rect.fromLTWH(left + tileSize, top + tileSize, tileSize, tileSize),
      lightTile,
    );

    // Stylized royal crown silhouette.
    final crownPath = Path()
      ..moveTo(w * 0.24, h * 0.68)
      ..lineTo(w * 0.20, h * 0.38)
      ..lineTo(w * 0.38, h * 0.50)
      ..lineTo(w * 0.50, h * 0.26)
      ..lineTo(w * 0.62, h * 0.50)
      ..lineTo(w * 0.80, h * 0.38)
      ..lineTo(w * 0.76, h * 0.68)
      ..close();

    final crownPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFFF0C96D),
          AppTheme.goldAccent,
          Color(0xFF9E6E21),
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h));

    canvas.drawPath(crownPath, crownPaint);

    // Crown base bar.
    final baseRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.24, h * 0.72, w * 0.52, h * 0.08),
      Radius.circular(w * 0.03),
    );
    canvas.drawRRect(baseRect, crownPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
