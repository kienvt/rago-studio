import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme/studio_tokens.dart';

/// Adaptive color helpers for authentic Apple Liquid Glass (macOS Tahoe / iOS 26).
/// Carefully calibrated translucency + specular top-edge sheen + vibrant underlying
/// ambient mesh so every frosted glass surface visibly refracts light instead of
/// looking like a flat solid color.
class GlassPalette {
  const GlassPalette({
    required this.isDark,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.glassTintTop,
    required this.glassTintBottom,
    required this.glassStrongTop,
    required this.glassStrongBottom,
    required this.glassSubtleTint,
    required this.specularSheen,
    required this.rimBorder,
    required this.divider,
    required this.shadowColor,
    required this.activeLensTop,
    required this.activeLensBottom,
    required this.activeAccentBg,
    required this.activeAccentFg,
  });

  final bool isDark;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color glassTintTop;
  final Color glassTintBottom;
  final Color glassStrongTop;
  final Color glassStrongBottom;
  final Color glassSubtleTint;
  final Color specularSheen;
  final Color rimBorder;
  final Color divider;
  final Color shadowColor;
  final Color activeLensTop;
  final Color activeLensBottom;
  final Color activeAccentBg;
  final Color activeAccentFg;

  static GlassPalette of(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (isDark) {
      return const GlassPalette(
        isDark: true,
        textPrimary: Color(0xFFF4F7FD),
        textSecondary: Color(0xFFBCC8DC),
        textMuted: Color(0xFF8392AD),
        // True translucent dark obsidian glass
        glassTintTop: Color(0x36FFFFFF),
        glassTintBottom: Color(0x140E1729),
        // Slightly denser reading glass for main workspace stage
        glassStrongTop: Color(0xA6131D32),
        glassStrongBottom: Color(0x8A0D1424),
        glassSubtleTint: Color(0x22FFFFFF),
        specularSheen: Color(0x4DFFFFFF),
        rimBorder: Color(0x3DFFFFFF),
        divider: Color(0x22FFFFFF),
        shadowColor: Color(0x66000000),
        activeLensTop: Color(0x4266B3FF),
        activeLensBottom: Color(0x1F2B83F6),
        activeAccentBg: Color(0x382A8BF2),
        activeAccentFg: Color(0xFF8ACAFF),
      );
    }
    return const GlassPalette(
      isDark: false,
      textPrimary: Color(0xFF0C1424),
      textSecondary: Color(0xFF3A475C),
      textMuted: Color(0xFF5D6B82),
      // True translucent crystal glass (46% -> 24% white so backdrop refracts visibly!)
      glassTintTop: Color(0x78FFFFFF),
      glassTintBottom: Color(0x40FFFFFF),
      // Cleaner reading glass for main content stage (74% -> 58%)
      glassStrongTop: Color(0xBDFFFFFF),
      glassStrongBottom: Color(0x94FFFFFF),
      glassSubtleTint: Color(0x52FFFFFF),
      specularSheen: Color(0xD8FFFFFF),
      rimBorder: Color(0xCCFFFFFF),
      divider: Color(0x1F0F172A),
      shadowColor: Color(0x240A2540),
      activeLensTop: Color(0xE8FFFFFF),
      activeLensBottom: Color(0xA8FFFFFF),
      activeAccentBg: Color(0x260060AF),
      activeAccentFg: StudioTokens.mobiBlue,
    );
  }
}

/// Luminous Apple-style Ambient Mesh Wallpaper behind every Liquid Glass panel.
/// Designed with real tonal contrast (Cerulean Sky, MobiFone Blue, Aurora Violet,
/// and warm Sovereign Gold/Rose light) so frosted glass panes clearly refract depth.
class LiquidGlassBackdrop extends StatelessWidget {
  const LiquidGlassBackdrop({
    super.key,
    required this.child,
    this.lowPowerMode = false,
  });

  final Widget child;
  final bool lowPowerMode;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (lowPowerMode) {
      return ColoredBox(
        color: isDark ? StudioTokens.darkCanvas : const Color(0xFFEDF2FA),
        child: child,
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? const [
                  Color(0xFF060B18),
                  Color(0xFF0F1B36),
                  Color(0xFF0A1226),
                  Color(0xFF141126),
                ]
              : const [
                  Color(0xFFBDD8FA),
                  Color(0xFFDCE8FC),
                  Color(0xFFEAE5FA),
                  Color(0xFFF6E9EC),
                ],
          stops: const [0.0, 0.36, 0.72, 1.0],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Vivid MobiFone Blue orb directly behind Left Sidebar & Top Bar for unmistakable glass refraction
          Positioned(
            top: -90,
            left: -70,
            width: 520,
            height: 520,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      StudioTokens.mobiBlue.withValues(
                        alpha: isDark ? 0.46 : 0.42,
                      ),
                      const Color(0xFF38BDF8).withValues(
                        alpha: isDark ? 0.18 : 0.22,
                      ),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.48, 1.0],
                  ),
                ),
              ),
            ),
          ),
          // Mid-left luminous cyan/indigo wave sweeping behind sidebar items
          Positioned(
            top: 260,
            left: -60,
            width: 380,
            height: 440,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      StudioTokens.piiViolet.withValues(
                        alpha: isDark ? 0.32 : 0.26,
                      ),
                      StudioTokens.mobiBlue.withValues(
                        alpha: isDark ? 0.14 : 0.16,
                      ),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.52, 1.0],
                  ),
                ),
              ),
            ),
          ),
          // Top-right Aurora Violet & Sky Ice light bloom
          Positioned(
            top: -110,
            right: -40,
            width: 480,
            height: 480,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      StudioTokens.piiViolet.withValues(
                        alpha: isDark ? 0.30 : 0.24,
                      ),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
          // Bottom-left & bottom-right warm Sovereign Gold / Civic Rose refraction
          Positioned(
            bottom: -110,
            left: 60,
            width: 420,
            height: 380,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      StudioTokens.starGold.withValues(
                        alpha: isDark ? 0.20 : 0.26,
                      ),
                      StudioTokens.civicRed.withValues(
                        alpha: isDark ? 0.16 : 0.16,
                      ),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.5, 1.0],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -120,
            right: 40,
            width: 460,
            height: 460,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      const Color(0xFF38BDF8).withValues(
                        alpha: isDark ? 0.20 : 0.24,
                      ),
                      StudioTokens.starGold.withValues(
                        alpha: isDark ? 0.10 : 0.14,
                      ),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.52, 1.0],
                  ),
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

/// Core Apple Liquid Glass surface with:
/// - True `BackdropFilter` frosted refraction (`sigmaX/Y`, auto-disabled in `lowPowerMode`)
/// - Multi-stop translucent liquid gradient + bright top-edge specular reflection highlight
/// - Crisp refractive double-rim border + airy floating ambient drop shadow
class LiquidGlassSurface extends StatelessWidget {
  const LiquidGlassSurface({
    super.key,
    required this.child,
    this.borderRadius = 18.0,
    this.blurSigma = 28.0,
    this.padding,
    this.margin,
    this.lowPowerMode = false,
    this.strong = false,
    this.tintColor,
    this.borderColor,
    this.showShadow = true,
  });

  final Widget child;
  final double borderRadius;
  final double blurSigma;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final bool lowPowerMode;
  final bool strong;
  final Color? tintColor;
  final Color? borderColor;
  final bool showShadow;

  @override
  Widget build(BuildContext context) {
    final g = GlassPalette.of(context);
    final radius = BorderRadius.circular(borderRadius);

    final decoration = BoxDecoration(
      borderRadius: radius,
      color: lowPowerMode
          ? (tintColor ?? (g.isDark ? StudioTokens.darkSurface : Colors.white))
          : null,
      gradient: lowPowerMode
          ? null
          : LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: tintColor != null
                  ? [
                      tintColor!.withValues(alpha: g.isDark ? 0.42 : 0.55),
                      tintColor!.withValues(alpha: g.isDark ? 0.20 : 0.28),
                    ]
                  : strong
                      ? [
                          g.glassStrongTop,
                          g.glassStrongBottom,
                        ]
                      : [
                          g.glassTintTop,
                          g.glassTintBottom,
                        ],
            ),
      border: Border.all(
        color: borderColor ??
            (lowPowerMode
                ? (g.isDark
                    ? StudioTokens.darkBorder
                    : StudioTokens.borderDefault)
                : g.rimBorder),
        width: lowPowerMode ? 1.0 : 1.25,
      ),
    );

    Widget glassBody = Container(
      padding: padding,
      decoration: decoration,
      child: child,
    );

    if (!lowPowerMode) {
      // Overlay subtle Apple specular liquid sheen at the top edge
      glassBody = Stack(
        fit: StackFit.passthrough,
        children: [
          glassBody,
          Positioned(
            top: 0,
            left: 14,
            right: 14,
            height: 1.5,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.transparent,
                      g.specularSheen,
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    }

    if (!lowPowerMode && blurSigma > 0) {
      glassBody = ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: glassBody,
        ),
      );
    } else {
      glassBody = ClipRRect(borderRadius: radius, child: glassBody);
    }

    // Wrap ambient elevation shadow OUTSIDE ClipRRect so it isn't clipped!
    if (showShadow && !lowPowerMode) {
      glassBody = DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: g.shadowColor,
              blurRadius: 28,
              offset: const Offset(0, 10),
              spreadRadius: -6,
            ),
          ],
        ),
        child: glassBody,
      );
    }

    if (margin != null) {
      return Padding(padding: margin!, child: glassBody);
    }
    return glassBody;
  }
}

/// Compact Apple Liquid Glass capsule pill (for Top Bar controls, Mobile Tab Bar,
/// active menu lenses, and segmented tabs).
class LiquidGlassPill extends StatelessWidget {
  const LiquidGlassPill({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    this.lowPowerMode = false,
    this.active = false,
    this.tintColor,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool lowPowerMode;
  final bool active;
  final Color? tintColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final g = GlassPalette.of(context);

    final inner = Container(
      padding: padding,
      decoration: BoxDecoration(
        gradient: active
            ? LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: tintColor != null
                    ? [
                        tintColor!.withValues(alpha: 0.9),
                        tintColor!.withValues(alpha: 0.65),
                      ]
                    : [g.activeLensTop, g.activeLensBottom],
              )
            : null,
        color: active ? null : (tintColor ?? g.glassSubtleTint),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: active ? g.rimBorder : g.divider,
          width: 1,
        ),
        boxShadow: active && !lowPowerMode
            ? [
                BoxShadow(
                  color: g.shadowColor.withValues(alpha: 0.12),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ]
            : null,
      ),
      child: child,
    );

    if (onTap == null) return inner;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: inner,
    );
  }
}
