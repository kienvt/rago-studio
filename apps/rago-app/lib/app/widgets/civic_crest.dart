import 'package:flutter/material.dart';
import '../theme/studio_theme.dart';
import '../theme/studio_tokens.dart';
import 'luminous_motion.dart';

/// Exact reproduction of the Stitch `GovAgent-Studio-24` Shield-Star 5 cánh (`Khiên – Sao`)
/// crest SVG with the MobiFone Blue -> Civic Red -> Star Gold linear gradient.
class CivicShieldCrest extends StatelessWidget {
  const CivicShieldCrest({super.key, this.size = 22});

  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _CivicShieldPainter(),
    );
  }
}

class _CivicShieldPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 24.0;
    final sy = size.height / 24.0;

    final shield = Path()
      ..moveTo(12 * sx, 2 * sy)
      ..lineTo(4 * sx, 5.5 * sy)
      ..lineTo(4 * sx, 11.5 * sy)
      ..cubicTo(4 * sx, 16.8 * sy, 7.4 * sx, 21.6 * sy, 12 * sx, 23 * sy)
      ..cubicTo(16.6 * sx, 21.6 * sy, 20 * sx, 16.8 * sy, 20 * sx, 11.5 * sy)
      ..lineTo(20 * sx, 5.5 * sy)
      ..close();

    final paint = Paint()
      ..shader = StudioTokens.civicSpectrumGradient.createShader(
        Rect.fromLTWH(2 * sx, 2 * sy, 20 * sx, 21 * sy),
      );
    canvas.drawPath(shield, paint);

    // 5-point star centered inside the shield
    final star = Path()
      ..moveTo(12 * sx, 6.8 * sy)
      ..lineTo(13.35 * sx, 10.1 * sy)
      ..lineTo(16.9 * sx, 10.1 * sy)
      ..lineTo(14.05 * sx, 12.15 * sy)
      ..lineTo(15.1 * sx, 15.5 * sy)
      ..lineTo(12 * sx, 13.45 * sy)
      ..lineTo(8.9 * sx, 15.5 * sy)
      ..lineTo(9.95 * sx, 12.15 * sy)
      ..lineTo(7.1 * sx, 10.1 * sy)
      ..lineTo(10.65 * sx, 10.1 * sy)
      ..close();

    canvas.drawPath(star, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// 1.5px Sovereign Tricolor Rotating Border Halo card (`#0060AF -> #E31837 -> #F5B700`),
/// backed by the real 60fps `SweepGradient` + inner sheen from `motion-preview.html`.
/// Automatically degrades to a flat crisp 1px border when `lowPowerMode == true`.
class CivicHaloCard extends StatelessWidget {
  const CivicHaloCard({
    super.key,
    required this.child,
    this.active = true,
    this.lowPowerMode = false,
    this.borderRadius = StudioTokens.radiusCard,
    this.backgroundColor,
  });

  final Widget child;
  final bool active;
  final bool lowPowerMode;
  final double borderRadius;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final resolvedBg = backgroundColor ??
        (isDark ? const Color(0xCC141D30) : const Color(0xD9FFFFFF));
    return LuminousRotatingHaloCard(
      active: active,
      lowPowerMode: lowPowerMode,
      borderRadius: borderRadius,
      backgroundColor: resolvedBg,
      child: child,
    );
  }
}

class ClassificationBadge extends StatelessWidget {
  const ClassificationBadge({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final style = StudioTokens.classificationStyle(label);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: style.bg,
        borderRadius: BorderRadius.circular(StudioTokens.radiusPill),
        border: Border.all(color: style.border, width: 1),
      ),
      child: Text(
        style.label,
        style: StudioTheme.mono(
          size: 11,
          weight: FontWeight.w600,
          color: style.fg,
        ),
      ),
    );
  }
}

class PiiTokenPill extends StatelessWidget {
  const PiiTokenPill({
    super.key,
    required this.displayText,
    this.maskedToken,
  });

  final String displayText;
  final String? maskedToken;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0x36A78BFA)
            : StudioTokens.piiVioletSoft.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: isDark ? const Color(0x66C4B5FD) : StudioTokens.piiVioletBorder,
          width: 1,
        ),
      ),
      child: Text(
        maskedToken == null
            ? displayText
            : '$displayText • Đã gửi dạng $maskedToken',
        style: StudioTheme.mono(
          size: 11.5,
          weight: FontWeight.w500,
          color: isDark ? const Color(0xFFDDD6FE) : StudioTokens.piiViolet,
        ),
      ),
    );
  }
}
