import 'package:flutter/material.dart';

import '../../app/theme.dart';

/// Interactive card button with subtle press animation and wooden/gold styling:
/// an icon, a short label and a forward arrow.
class WoodenActionCard extends StatefulWidget {
  const WoodenActionCard({
    super.key,
    required this.title,
    required this.icon,
    required this.onTap,
    this.isPrimary = false,
    this.animationsEnabled = true,
  });

  final String title;
  final IconData icon;
  final VoidCallback onTap;
  final bool isPrimary;
  final bool animationsEnabled;

  @override
  State<WoodenActionCard> createState() => _WoodenActionCardState();
}

class _WoodenActionCardState extends State<WoodenActionCard> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final primary = widget.isPrimary;
    final gradientColors = primary
        ? const [Color(0xFF2C3038), Color(0xFF1E2128)]
        : const [Color(0xFF23262D), Color(0xFF1B1E24)];

    final borderColor = primary
        ? AppTheme.goldAccent.withValues(alpha: 0.55)
        : AppTheme.dividerColor;

    return AnimatedScale(
      scale: (widget.animationsEnabled && _pressed) ? 0.98 : 1.0,
      duration: widget.animationsEnabled
          ? const Duration(milliseconds: 110)
          : Duration.zero,
      curve: Curves.easeOut,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onTap,
          onTapDown: (_) => _setPressed(true),
          onTapUp: (_) => _setPressed(false),
          onTapCancel: () => _setPressed(false),
          borderRadius: BorderRadius.circular(20),
          splashColor: AppTheme.goldAccent.withValues(alpha: 0.14),
          highlightColor: AppTheme.goldAccent.withValues(alpha: 0.06),
          child: Ink(
            padding: EdgeInsets.symmetric(
              horizontal: primary ? 20 : 16,
              vertical: primary ? 20 : 14,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: gradientColors,
              ),
              border: Border.all(color: borderColor, width: primary ? 1.4 : 1),
              boxShadow: primary
                  ? [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.35),
                        blurRadius: 16,
                        offset: const Offset(0, 8),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              children: [
                Container(
                  width: primary ? 52 : 44,
                  height: primary ? 52 : 44,
                  decoration: BoxDecoration(
                    color: primary
                        ? AppTheme.goldAccent.withValues(alpha: 0.16)
                        : const Color(0xFF16181D),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppTheme.goldAccent.withValues(
                        alpha: primary ? 0.9 : 0.55,
                      ),
                      width: primary ? 2 : 1.4,
                    ),
                  ),
                  child: Icon(
                    widget.icon,
                    color: primary ? AppTheme.goldAccent : AppTheme.textPrimary,
                    size: primary ? 26 : 22,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    widget.title,
                    style: TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: primary ? 20 : 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 16,
                  color: primary ? AppTheme.goldAccent : AppTheme.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
