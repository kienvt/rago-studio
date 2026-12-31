import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import '../theme/studio_theme.dart';
import '../theme/studio_tokens.dart';

/// Exact 60fps Flutter implementations of all 6 Sovereign Luminous animations
/// from `design/stitch/motion-preview.html` (Xanh MobiFone `#0060AF` • Đỏ Son
/// `#E31837` • Vàng Sao `#F5B700` • Trắng Ngọc Trai `#FFFFFF`).
///
/// Every widget honors `lowPowerMode` so low-power 2-core devices (Surface Go 2)
/// gracefully degrade to crisp flat 1px borders with zero animation overhead.

// ============================================================================
// 1. BREATHING SOVEREIGN SHIELD-STAR CREST (`.crest-icon` — 2.5s ease-in-out)
// ============================================================================
class SovereignBreathingCrest extends StatefulWidget {
  const SovereignBreathingCrest({
    super.key,
    this.size = 18,
    this.outlined = true,
    this.lowPowerMode = false,
  });

  final double size;
  final bool outlined;
  final bool lowPowerMode;

  @override
  State<SovereignBreathingCrest> createState() =>
      _SovereignBreathingCrestState();
}

class _SovereignBreathingCrestState extends State<SovereignBreathingCrest>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    );
    if (!widget.lowPowerMode) {
      _ctrl.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant SovereignBreathingCrest oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.lowPowerMode && _ctrl.isAnimating) {
      _ctrl.stop();
      _ctrl.value = 0.5;
    } else if (!widget.lowPowerMode && !_ctrl.isAnimating) {
      _ctrl.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        final t = Curves.easeInOut.transform(_ctrl.value);
        final scale = widget.lowPowerMode ? 1.0 : 0.94 + (0.15 * t);
        final glowColor = Color.lerp(
          StudioTokens.mobiBlue.withValues(alpha: 0.32),
          StudioTokens.civicRed.withValues(alpha: 0.42),
          t,
        )!;
        final blur = 4.0 + 5.0 * t;

        return Transform.scale(
          scale: scale,
          child: Container(
            width: widget.size,
            height: widget.size,
            decoration: widget.lowPowerMode
                ? null
                : BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: glowColor,
                        blurRadius: blur,
                        spreadRadius: -2,
                      ),
                    ],
                  ),
            child: CustomPaint(
              size: Size.square(widget.size),
              painter: _SovereignCrestPainter(outlined: widget.outlined),
            ),
          ),
        );
      },
    );
  }
}

class _SovereignCrestPainter extends CustomPainter {
  const _SovereignCrestPainter({required this.outlined});

  final bool outlined;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 24.0;
    final sy = size.height / 24.0;
    final rect = Rect.fromLTWH(2 * sx, 2 * sy, 20 * sx, 20 * sy);
    final shader = StudioTokens.civicSpectrumGradient.createShader(rect);

    final shield = Path()
      ..moveTo(12 * sx, 2.2 * sy)
      ..lineTo(19.5 * sx, 5.4 * sy)
      ..lineTo(19.5 * sx, 11.6 * sy)
      ..cubicTo(19.5 * sx, 16.4 * sy, 16.3 * sx, 20.4 * sy, 12 * sx, 21.8 * sy)
      ..cubicTo(7.7 * sx, 20.4 * sy, 4.5 * sx, 16.4 * sy, 4.5 * sx, 11.6 * sy)
      ..lineTo(4.5 * sx, 5.4 * sy)
      ..close();

    final star = Path()
      ..moveTo(12 * sx, 6.8 * sy)
      ..lineTo(13.3 * sx, 10.1 * sy)
      ..lineTo(16.8 * sx, 10.3 * sy)
      ..lineTo(14.1 * sx, 12.6 * sy)
      ..lineTo(15.0 * sx, 16.0 * sy)
      ..lineTo(12 * sx, 14.1 * sy)
      ..lineTo(9.0 * sx, 16.0 * sy)
      ..lineTo(9.9 * sx, 12.6 * sy)
      ..lineTo(7.2 * sx, 10.3 * sy)
      ..lineTo(10.7 * sx, 10.1 * sy)
      ..close();

    if (outlined) {
      canvas.drawPath(
        shield,
        Paint()
          ..shader = shader
          ..colorFilter = const ColorFilter.mode(
            Color(0x2EFFFFFF),
            BlendMode.dstIn,
          ),
      );
      canvas.drawPath(
        shield,
        Paint()
          ..shader = shader
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.7 * sx
          ..strokeJoin = StrokeJoin.round,
      );
      canvas.drawPath(star, Paint()..shader = shader);
    } else {
      canvas.drawPath(shield, Paint()..shader = shader);
      canvas.drawPath(star, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(covariant _SovereignCrestPainter oldDelegate) =>
      oldDelegate.outlined != outlined;
}

// ============================================================================
// 2. LUMINOUS ROTATING BORDER HALO (`.halo-shell` + `.halo-inner::after`)
//    Exact conic-gradient stops rotating 360° in 2.6s + inner diagonal sheen
// ============================================================================
class LuminousRotatingHaloCard extends StatefulWidget {
  const LuminousRotatingHaloCard({
    super.key,
    required this.child,
    this.active = true,
    this.lowPowerMode = false,
    this.borderRadius = 9.0,
    this.backgroundColor = StudioTokens.bgSurface,
    this.showInnerSheen = true,
  });

  final Widget child;
  final bool active;
  final bool lowPowerMode;
  final double borderRadius;
  final Color backgroundColor;
  final bool showInnerSheen;

  @override
  State<LuminousRotatingHaloCard> createState() =>
      _LuminousRotatingHaloCardState();
}

class _LuminousRotatingHaloCardState extends State<LuminousRotatingHaloCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    );
    if (widget.active && !widget.lowPowerMode) {
      _ctrl.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant LuminousRotatingHaloCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final shouldRun = widget.active && !widget.lowPowerMode;
    if (shouldRun && !_ctrl.isAnimating) {
      _ctrl.repeat();
    } else if (!shouldRun && _ctrl.isAnimating) {
      _ctrl.stop();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.active) {
      return Container(
        decoration: BoxDecoration(
          color: widget.backgroundColor,
          borderRadius: BorderRadius.circular(widget.borderRadius),
          border: Border.all(color: StudioTokens.borderDefault, width: 1),
        ),
        child: widget.child,
      );
    }

    if (widget.lowPowerMode) {
      return Container(
        decoration: BoxDecoration(
          color: widget.backgroundColor,
          borderRadius: BorderRadius.circular(widget.borderRadius),
          border: Border.all(color: StudioTokens.mobiBlue, width: 1.5),
        ),
        child: widget.child,
      );
    }

    final innerRadius = math.max(0.0, widget.borderRadius - 1.5);
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, child) {
        final angle = _ctrl.value * 2 * math.pi;
        final sheenX = -1.6 + (_ctrl.value * 3.2);
        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.borderRadius),
            boxShadow: [
              BoxShadow(
                color: StudioTokens.mobiBlue.withValues(alpha: 0.11),
                blurRadius: 18,
                spreadRadius: 0,
              ),
            ],
          ),
          child: CustomPaint(
            painter: _RotatingHaloBorderPainter(
              angle: angle,
              borderRadius: widget.borderRadius,
              strokeWidth: 1.6,
            ),
            child: Padding(
              padding: const EdgeInsets.all(1.5),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(innerRadius),
                child: Stack(
                  children: [
                    Container(
                      color: widget.backgroundColor,
                      child: child,
                    ),
                    if (widget.showInnerSheen)
                      Positioned.fill(
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment(sheenX - 0.7, -0.3),
                                end: Alignment(sheenX + 0.7, 0.3),
                                colors: [
                                  Colors.transparent,
                                  StudioTokens.mobiBlue.withValues(alpha: 0.06),
                                  StudioTokens.civicRed.withValues(alpha: 0.06),
                                  StudioTokens.starGold.withValues(alpha: 0.06),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
      child: widget.child,
    );
  }
}

class _RotatingHaloBorderPainter extends CustomPainter {
  const _RotatingHaloBorderPainter({
    required this.angle,
    required this.borderRadius,
    required this.strokeWidth,
  });

  final double angle;
  final double borderRadius;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(strokeWidth / 2),
      Radius.circular(borderRadius),
    );
    final gradient = SweepGradient(
      transform: GradientRotation(angle),
      colors: const [
        Color(0xE0DFE3EA), // 0deg
        Color(0xF20060AF), // 60deg Xanh MobiFone
        Color(0xE62589E8), // 105deg Mobi Sky
        Color(0xE0E31837), // 165deg Đỏ Son
        Color(0xEBF5B700), // 215deg Vàng Sao
        Color(0xD1DFE3EA), // 275deg
        Color(0xE0DFE3EA), // 360deg
      ],
      stops: const [0.0, 0.167, 0.292, 0.458, 0.597, 0.764, 1.0],
    );
    final paint = Paint()
      ..shader = gradient.createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(covariant _RotatingHaloBorderPainter oldDelegate) =>
      oldDelegate.angle != angle;
}

// ============================================================================
// 3. LUMINOUS SPINNER RING (`.lum-ring` — 0.9s linear infinite conic ring)
// ============================================================================
class LuminousSpinnerRing extends StatefulWidget {
  const LuminousSpinnerRing({
    super.key,
    this.size = 15,
    this.lowPowerMode = false,
  });

  final double size;
  final bool lowPowerMode;

  @override
  State<LuminousSpinnerRing> createState() => _LuminousSpinnerRingState();
}

class _LuminousSpinnerRingState extends State<LuminousSpinnerRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    if (!widget.lowPowerMode) {
      _ctrl.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant LuminousSpinnerRing oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.lowPowerMode && _ctrl.isAnimating) {
      _ctrl.stop();
    } else if (!widget.lowPowerMode && !_ctrl.isAnimating) {
      _ctrl.repeat();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) => Transform.rotate(
        angle: _ctrl.value * 2 * math.pi,
        child: CustomPaint(
          size: Size.square(widget.size),
          painter: _LuminousRingPainter(),
        ),
      ),
    );
  }
}

class _LuminousRingPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    const sweep = SweepGradient(
      colors: [
        StudioTokens.mobiBlue,
        Color(0xFF2589E8),
        StudioTokens.civicRed,
        StudioTokens.starGold,
        Colors.transparent,
      ],
      stops: [0.0, 0.25, 0.52, 0.72, 0.85],
    );
    final paint = Paint()
      ..shader = sweep.createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      rect.deflate(1.4),
      0,
      math.pi * 1.65,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ============================================================================
// 4. SOVEREIGN THINKING SHIMMER TEXT (`.lum-shimmer-text` — 2.2s linear)
// ============================================================================
class SovereignShimmerText extends StatefulWidget {
  const SovereignShimmerText(
    this.text, {
    super.key,
    this.style,
    this.lowPowerMode = false,
  });

  final String text;
  final TextStyle? style;
  final bool lowPowerMode;

  @override
  State<SovereignShimmerText> createState() => _SovereignShimmerTextState();
}

class _SovereignShimmerTextState extends State<SovereignShimmerText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
    if (!widget.lowPowerMode) {
      _ctrl.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant SovereignShimmerText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.lowPowerMode && _ctrl.isAnimating) {
      _ctrl.stop();
    } else if (!widget.lowPowerMode && !_ctrl.isAnimating) {
      _ctrl.repeat();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final baseStyle = widget.style ??
        const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: Color(0xFF374151),
        );
    if (widget.lowPowerMode) {
      return Text(widget.text, style: baseStyle);
    }

    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, child) {
        final slide = -1.2 + (_ctrl.value * 2.4);
        return ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (bounds) => LinearGradient(
            begin: Alignment(slide - 0.85, 0),
            end: Alignment(slide + 0.85, 0),
            colors: const [
              Color(0xFF374151),
              Color(0xFF374151),
              StudioTokens.mobiBlue,
              StudioTokens.civicRed,
              Color(0xFFC98A00),
              Color(0xFF374151),
              Color(0xFF374151),
            ],
            stops: const [0.0, 0.25, 0.43, 0.51, 0.59, 0.75, 1.0],
          ).createShader(bounds),
          child: child,
        );
      },
      child: Text(widget.text, style: baseStyle.copyWith(color: Colors.white)),
    );
  }
}

// ============================================================================
// 5. LUMINOUS TOKEN BLOOM STREAMING (`.lum-word` — 550ms per word bloom)
// ============================================================================
class LuminousTokenBloomText extends StatefulWidget {
  const LuminousTokenBloomText({
    super.key,
    required this.text,
    this.isStreaming = false,
    this.lowPowerMode = false,
    this.replaySeed = 0,
    this.wordIntervalMs = 68,
    this.style,
  });

  final String text;
  final bool isStreaming;
  final bool lowPowerMode;
  final int replaySeed;
  final int wordIntervalMs;
  final TextStyle? style;

  @override
  State<LuminousTokenBloomText> createState() => _LuminousTokenBloomTextState();
}

class _LuminousTokenBloomTextState extends State<LuminousTokenBloomText> {
  Timer? _timer;
  int _visibleCount = 0;
  List<String> _words = const [];

  @override
  void initState() {
    super.initState();
    _initWords(restart: true);
  }

  @override
  void didUpdateWidget(covariant LuminousTokenBloomText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.replaySeed != widget.replaySeed) {
      _initWords(restart: true);
    } else if (oldWidget.text != widget.text) {
      _initWords(restart: false);
    }
  }

  void _initWords({required bool restart}) {
    _words = widget.text
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();

    if (widget.lowPowerMode) {
      _timer?.cancel();
      _visibleCount = _words.length;
      return;
    }

    if (restart) {
      _timer?.cancel();
      _visibleCount = 0;
    }

    if (_visibleCount < _words.length && (_timer == null || !_timer!.isActive)) {
      _timer = Timer.periodic(
        Duration(milliseconds: widget.wordIntervalMs),
        (timer) {
          if (!mounted) {
            timer.cancel();
            return;
          }
          if (_visibleCount >= _words.length) {
            timer.cancel();
            return;
          }
          setState(() => _visibleCount++);
        },
      );
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final baseStyle = widget.style ??
        const TextStyle(
          fontSize: 13.5,
          height: 1.65,
          color: StudioTokens.textPrimary,
        );

    final shown = _words.take(_visibleCount).toList();
    final stillBlooming = _visibleCount < _words.length || widget.isStreaming;

    return Wrap(
      spacing: 4,
      runSpacing: 3,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (int i = 0; i < shown.length; i++)
          _BloomingWord(
            key: ValueKey('${widget.replaySeed}_$i'),
            word: shown[i],
            style: baseStyle,
            lowPowerMode: widget.lowPowerMode,
          ),
        if (stillBlooming && !widget.lowPowerMode)
          const SovereignBreathingCrest(size: 14, outlined: true),
      ],
    );
  }
}

class _BloomingWord extends StatefulWidget {
  const _BloomingWord({
    super.key,
    required this.word,
    required this.style,
    required this.lowPowerMode,
  });

  final String word;
  final TextStyle style;
  final bool lowPowerMode;

  @override
  State<_BloomingWord> createState() => _BloomingWordState();
}

class _BloomingWordState extends State<_BloomingWord>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    );
    if (widget.lowPowerMode) {
      _ctrl.value = 1.0;
    } else {
      _ctrl.forward();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isCitation =
        RegExp(r'^\[\d+\]\.?$').hasMatch(widget.word);

    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) {
        final t = const Cubic(0.22, 1.0, 0.36, 1.0).transform(_ctrl.value);
        final opacity = t.clamp(0.0, 1.0);
        final color = t < 0.48
            ? Color.lerp(StudioTokens.mobiBlue, const Color(0xFF004C8C), t / 0.48)!
            : Color.lerp(
                const Color(0xFF004C8C),
                widget.style.color ?? StudioTokens.textPrimary,
                (t - 0.48) / 0.52,
              )!;

        final shadows = t >= 0.98
            ? const <Shadow>[]
            : t < 0.48
                ? [
                    Shadow(
                      color: StudioTokens.mobiBlue.withValues(alpha: 0.72 * (1 - t)),
                      blurRadius: 11 * (1 - t),
                    ),
                    Shadow(
                      color: StudioTokens.civicRed.withValues(alpha: 0.35 * (1 - t)),
                      blurRadius: 18 * (1 - t),
                    ),
                  ]
                : [
                    Shadow(
                      color: StudioTokens.starGold.withValues(alpha: 0.32 * (1 - t)),
                      blurRadius: 7 * (1 - t),
                    ),
                  ];

        if (isCitation) {
          final clean = widget.word.replaceAll('.', '');
          return Opacity(
            opacity: opacity,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: StudioTokens.mobiBlueSoft,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                clean,
                style: StudioTheme.mono(
                  size: 11,
                  weight: FontWeight.w600,
                  color: StudioTokens.mobiBlue,
                ),
              ),
            ),
          );
        }

        return Opacity(
          opacity: opacity,
          child: Text(
            widget.word,
            style: widget.style.copyWith(color: color, shadows: shadows),
          ),
        );
      },
    );
  }
}

// ============================================================================
// 6. FROSTED PEARL SKELETON (`.pearl-skeleton` — drifting tricolor aura + bars)
// ============================================================================
class FrostedPearlSkeleton extends StatefulWidget {
  const FrostedPearlSkeleton({
    super.key,
    this.lowPowerMode = false,
    this.title,
  });

  final bool lowPowerMode;
  final String? title;

  @override
  State<FrostedPearlSkeleton> createState() => _FrostedPearlSkeletonState();
}

class _FrostedPearlSkeletonState extends State<FrostedPearlSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
    if (!widget.lowPowerMode) {
      _ctrl.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant FrostedPearlSkeleton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.lowPowerMode && _ctrl.isAnimating) {
      _ctrl.stop();
    } else if (!widget.lowPowerMode && !_ctrl.isAnimating) {
      _ctrl.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(9),
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, _) {
          final t = Curves.easeInOut.transform(_ctrl.value);
          final sheen = -1.4 + (t * 2.8);
          return Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFAFBFD),
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: const Color(0xFFE2E8F4)),
            ),
            child: Stack(
              children: [
                if (!widget.lowPowerMode)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _PearlAuraPainter(progress: t),
                      ),
                    ),
                  ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (widget.title != null) ...[
                      Row(
                        children: [
                          SovereignBreathingCrest(
                            size: 14,
                            lowPowerMode: widget.lowPowerMode,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: SovereignShimmerText(
                              widget.title!,
                              lowPowerMode: widget.lowPowerMode,
                              style: StudioTheme.mono(
                                size: 11,
                                weight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                    ],
                    Row(
                      children: [
                        Expanded(
                          child: _ShimmerBar(
                            widthFactor: 0.68,
                            height: 12,
                            sheen: sheen,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          width: 56,
                          height: 16,
                          decoration: BoxDecoration(
                            color: const Color(0xFFE2E8F0),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _ShimmerBar(widthFactor: 0.38, height: 9, sheen: sheen),
                    const SizedBox(height: 10),
                    _ShimmerBar(widthFactor: 1.0, height: 10, sheen: sheen),
                    const SizedBox(height: 8),
                    _ShimmerBar(widthFactor: 0.90, height: 10, sheen: sheen),
                    const SizedBox(height: 8),
                    _ShimmerBar(widthFactor: 0.72, height: 10, sheen: sheen),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ShimmerBar extends StatelessWidget {
  const _ShimmerBar({
    required this.widthFactor,
    required this.height,
    required this.sheen,
  });

  final double widthFactor;
  final double height;
  final double sheen;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: FractionallySizedBox(
        widthFactor: widthFactor,
        child: Container(
          height: height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(5),
            gradient: LinearGradient(
              begin: Alignment(sheen - 0.8, 0),
              end: Alignment(sheen + 0.8, 0),
              colors: const [
                Color(0xBFE2E8F0),
                Color(0xF5FFFFFF),
                Color(0xD1DBEAFE),
                Color(0xBFE2E8F0),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PearlAuraPainter extends CustomPainter {
  const _PearlAuraPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final dx = 28 * progress;
    final dy = 14 * progress;
    void drawOrb(Offset center, double radius, Color color) {
      final rect = Rect.fromCircle(center: center, radius: radius);
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [color, color.withValues(alpha: 0)],
        ).createShader(rect);
      canvas.drawCircle(center, radius, paint);
    }

    drawOrb(
      Offset(size.width * 0.24 + dx, size.height * 0.35 + dy),
      size.width * 0.42,
      StudioTokens.mobiBlue.withValues(alpha: 0.16),
    );
    drawOrb(
      Offset(size.width * 0.78 - dx, size.height * 0.72 - dy),
      size.width * 0.38,
      StudioTokens.civicRed.withValues(alpha: 0.12),
    );
    drawOrb(
      Offset(size.width * 0.52, size.height * 0.25 + dy * 0.6),
      size.width * 0.34,
      StudioTokens.starGold.withValues(alpha: 0.14),
    );
  }

  @override
  bool shouldRepaint(covariant _PearlAuraPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

// ============================================================================
// 7. AURORA DE-BLUR BLOOMING REVEAL (`.reveal-stage` — 3-phase crystallize)
// ============================================================================
enum RevealPhase { loading, emerging, ready }

class AuroraDeblurReveal extends StatefulWidget {
  const AuroraDeblurReveal({
    super.key,
    required this.child,
    required this.phase,
    this.badgeText = 'Đang kết tinh hình ảnh & biểu đồ...',
    this.lowPowerMode = false,
  });

  final Widget child;
  final RevealPhase phase;
  final String badgeText;
  final bool lowPowerMode;

  @override
  State<AuroraDeblurReveal> createState() => _AuroraDeblurRevealState();
}

class _AuroraDeblurRevealState extends State<AuroraDeblurReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _orbCtrl;

  @override
  void initState() {
    super.initState();
    _orbCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4200),
    );
    if (!widget.lowPowerMode) {
      _orbCtrl.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _orbCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final targetBlur = widget.lowPowerMode
        ? 0.0
        : switch (widget.phase) {
            RevealPhase.loading => 14.0,
            RevealPhase.emerging => 5.0,
            RevealPhase.ready => 0.0,
          };
    final targetOpacity = switch (widget.phase) {
      RevealPhase.loading => 0.28,
      RevealPhase.emerging => 0.76,
      RevealPhase.ready => 1.0,
    };
    final targetScale = switch (widget.phase) {
      RevealPhase.loading => 1.03,
      RevealPhase.emerging => 1.01,
      RevealPhase.ready => 1.0,
    };
    final veilOpacity = switch (widget.phase) {
      RevealPhase.loading => 1.0,
      RevealPhase.emerging => 0.50,
      RevealPhase.ready => 0.0,
    };

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFFF9FBFF),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFDCE5F2)),
        ),
        child: Stack(
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(end: targetBlur),
              duration: const Duration(milliseconds: 1100),
              curve: const Cubic(0.22, 1.0, 0.36, 1.0),
              builder: (context, blur, child) {
                return AnimatedOpacity(
                  opacity: targetOpacity,
                  duration: const Duration(milliseconds: 1000),
                  child: AnimatedScale(
                    scale: targetScale,
                    duration: const Duration(milliseconds: 1100),
                    curve: const Cubic(0.22, 1.0, 0.36, 1.0),
                    child: blur > 0.2
                        ? ImageFiltered(
                            imageFilter: ImageFilter.blur(
                              sigmaX: blur,
                              sigmaY: blur,
                            ),
                            child: child,
                          )
                        : child,
                  ),
                );
              },
              child: widget.child,
            ),

            // Drifting Sovereign Aurora Orbs Veil
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedOpacity(
                  opacity: widget.lowPowerMode ? 0.0 : veilOpacity,
                  duration: const Duration(milliseconds: 1000),
                  child: AnimatedBuilder(
                    animation: _orbCtrl,
                    builder: (_, __) => CustomPaint(
                      painter: _AuroraVeilPainter(
                        t: Curves.easeInOut.transform(_orbCtrl.value),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Floating Frosted Center Badge
            Positioned.fill(
              child: IgnorePointer(
                child: Center(
                  child: AnimatedOpacity(
                    opacity: widget.phase == RevealPhase.ready ? 0.0 : 1.0,
                    duration: const Duration(milliseconds: 500),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.90),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: Colors.white),
                        boxShadow: [
                          BoxShadow(
                            color: StudioTokens.mobiBlue.withValues(alpha: 0.14),
                            blurRadius: 18,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SovereignBreathingCrest(
                            size: 15,
                            lowPowerMode: widget.lowPowerMode,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            widget.badgeText,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF004687),
                            ),
                          ),
                        ],
                      ),
                    ),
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

class _AuroraVeilPainter extends CustomPainter {
  const _AuroraVeilPainter({required this.t});

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    void orb(Offset c, double r, List<Color> colors, List<double> stops) {
      final rect = Rect.fromCircle(center: c, radius: r);
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(colors: colors, stops: stops)
              .createShader(rect),
      );
    }

    // Orb 1: Xanh MobiFone (#0060AF)
    orb(
      Offset(size.width * 0.18 + 64 * t, size.height * 0.20 + 26 * t),
      125 * (0.95 + 0.22 * t),
      [
        StudioTokens.mobiBlue.withValues(alpha: 0.44),
        const Color(0xFF2589E8).withValues(alpha: 0.20),
        StudioTokens.mobiBlue.withValues(alpha: 0),
      ],
      const [0.0, 0.48, 0.78],
    );

    // Orb 2: Đỏ Son (#E31837)
    orb(
      Offset(size.width * 0.82 - 58 * t, size.height * 0.82 - 24 * t),
      120 * (1.06 - 0.14 * t),
      [
        StudioTokens.civicRed.withValues(alpha: 0.34),
        const Color(0xFFFB7185).withValues(alpha: 0.16),
        StudioTokens.civicRed.withValues(alpha: 0),
      ],
      const [0.0, 0.48, 0.78],
    );

    // Orb 3: Vàng Sao (#F5B700) + Trắng Ngọc Trai
    final pulse = math.sin(t * math.pi);
    orb(
      Offset(size.width * 0.50, size.height * 0.48),
      105 * (0.88 + 0.34 * pulse),
      [
        StudioTokens.starGold.withValues(alpha: 0.32),
        Colors.white.withValues(alpha: 0.72),
        StudioTokens.starGold.withValues(alpha: 0),
      ],
      const [0.0, 0.46, 0.80],
    );
  }

  @override
  bool shouldRepaint(covariant _AuroraVeilPainter oldDelegate) =>
      oldDelegate.t != t;
}

// ============================================================================
// 8. LUMINOUS PROGRESS BAR & PII BLOOM SWEEP (`.lum-progress-fill`, `.pii-bloom-wave`)
// ============================================================================
class LuminousProgressBar extends StatefulWidget {
  const LuminousProgressBar({
    super.key,
    required this.value,
    this.height = 7,
    this.lowPowerMode = false,
  });

  final double value;
  final double height;
  final bool lowPowerMode;

  @override
  State<LuminousProgressBar> createState() => _LuminousProgressBarState();
}

class _LuminousProgressBarState extends State<LuminousProgressBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2100),
    );
    if (!widget.lowPowerMode) {
      _ctrl.repeat();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: widget.height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFFE9EFF7),
        borderRadius: BorderRadius.circular(999),
      ),
      clipBehavior: Clip.antiAlias,
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, __) {
          final shift = -1.0 + (_ctrl.value * 2.0);
          return FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: widget.value.clamp(0.05, 1.0),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                gradient: LinearGradient(
                  begin: Alignment(shift, 0),
                  end: Alignment(shift + 1.5, 0),
                  tileMode: TileMode.mirror,
                  colors: const [
                    StudioTokens.mobiBlue,
                    Color(0xFF2589E8),
                    StudioTokens.civicRed,
                    StudioTokens.starGold,
                  ],
                ),
                boxShadow: widget.lowPowerMode
                    ? null
                    : [
                        BoxShadow(
                          color: StudioTokens.mobiBlue.withValues(alpha: 0.32),
                          blurRadius: 10,
                        ),
                      ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class PiiBloomWaveContainer extends StatefulWidget {
  const PiiBloomWaveContainer({
    super.key,
    required this.child,
    this.active = true,
    this.lowPowerMode = false,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
  });

  final Widget child;
  final bool active;
  final bool lowPowerMode;
  final EdgeInsets padding;

  @override
  State<PiiBloomWaveContainer> createState() => _PiiBloomWaveContainerState();
}

class _PiiBloomWaveContainerState extends State<PiiBloomWaveContainer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  bool get _shouldAnimate => widget.active && !widget.lowPowerMode;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    );
    if (_shouldAnimate) {
      _ctrl.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant PiiBloomWaveContainer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_shouldAnimate && !_ctrl.isAnimating) {
      _ctrl.repeat();
    } else if (!_shouldAnimate && _ctrl.isAnimating) {
      _ctrl.stop();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? const Color(0xCC182640) : const Color(0xF2F4F8FF),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isDark ? const Color(0x3893C5FD) : const Color(0xFFD8E4F8),
          ),
        ),
        child: Stack(
          children: [
            if (_shouldAnimate)
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _ctrl,
                    builder: (_, __) {
                      final x = -1.6 + (_ctrl.value * 3.2);
                      return DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment(x - 0.55, 0),
                            end: Alignment(x + 0.55, 0),
                            colors: [
                              Colors.transparent,
                              StudioTokens.mobiBlue.withValues(alpha: 0.14),
                              StudioTokens.civicRed.withValues(alpha: 0.14),
                              StudioTokens.starGold.withValues(alpha: 0.16),
                              Colors.white.withValues(alpha: 0.45),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            Padding(padding: widget.padding, child: widget.child),
          ],
        ),
      ),
    );
  }
}
