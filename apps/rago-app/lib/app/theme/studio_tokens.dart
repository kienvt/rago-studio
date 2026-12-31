import 'package:flutter/material.dart';

/// Canonical Civic Ledger (MobiFone × Bộ Công an) Design Tokens synced 1:1
/// from Stitch project `GovAgent-Studio-24` (`design/stitch/STITCH_DESIGN_SYSTEM.md`
/// and `design/stitch/screens/*.html`).
abstract final class StudioTokens {
  // Surfaces & Borders (Flat Minimalist Light Mode — zero heavy shadows)
  static const Color bgCanvas = Color(0xFFF7F8FA);
  static const Color bgSurface = Color(0xFFFFFFFF);
  static const Color bgSubtle = Color(0xFFF2F4F6);
  static const Color bgContainer = Color(0xFFEDEEF0);
  static const Color borderDefault = Color(0xFFDFE3EA);
  static const Color borderStrong = Color(0xFFC4C5D7);

  // Dark Mode tokens (aligned with DESIGN.md)
  static const Color darkCanvas = Color(0xFF0E1116);
  static const Color darkSurface = Color(0xFF161B22);
  static const Color darkSubtle = Color(0xFF1F2630);
  static const Color darkBorder = Color(0xFF2B3340);

  // Typography colors
  static const Color textPrimary = Color(0xFF191C1E);
  static const Color textSecondary = Color(0xFF434655);
  static const Color textMuted = Color(0xFF747686);

  // Sovereign Brand Accents (Xanh MobiFone • Đỏ Son • Vàng Sao)
  static const Color mobiBlue = Color(0xFF0060AF);
  static const Color mobiBlueDark = Color(0xFF004886);
  static const Color mobiBlueSoft = Color(0xFFEFF6FF);
  static const Color mobiBlueFixed = Color(0xFFDCE1FF);

  static const Color civicRed = Color(0xFFE31837);
  static const Color civicRedSoft = Color(0xFFFFF5F6);
  static const Color starGold = Color(0xFFF5B700);

  // PII Masked Token Highlight (Stitch `04-main-workspace.html` & `20-mobile-chat-citation.html`)
  static const Color piiViolet = Color(0xFF712AE2);
  static const Color piiVioletSoft = Color(0xFFEADDFF);
  static const Color piiVioletBorder = Color(0xFFD2BBFF);

  // Semantic / Diff / Status
  static const Color emerald = Color(0xFF059669);
  static const Color emeraldSoft = Color(0xFFECFDF5);
  static const Color emeraldText = Color(0xFF065F46);

  static const Color amber = Color(0xFFD97706);
  static const Color amberSoft = Color(0xFFFFFBEB);
  static const Color amberBorder = Color(0xFFFDE68A);

  static const Color crimson = Color(0xFFDC2626);
  static const Color crimsonSoft = Color(0xFFFEF2F2);
  static const Color crimsonText = Color(0xFF991B1B);

  static const Color terminalBg = Color(0xFF191C1E);
  static const Color terminalFg = Color(0xFFF0F1F3);

  // Radii (Apple Liquid Glass modern geometry)
  static const double radiusToken = 6.0;
  static const double radiusCard = 14.0;
  static const double radiusPanel = 20.0;
  static const double radiusComposer = 22.0;
  static const double radiusPill = 999.0;

  // Layout Chrome Dimensions
  static const double desktopTopBarHeight = 48.0;
  static const double desktopLeftRailWidth = 244.0;
  static const double desktopRightDrawerWidth = 320.0;
  static const double mobileTopBarHeight = 54.0;
  static const double mobileBottomNavHeight = 68.0;
  static const double desktopBreakpoint = 920.0;

  // Sovereign 3-color gradient (MobiFone Blue -> Civic Red -> Star Gold)
  static const LinearGradient civicSpectrumGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [mobiBlue, civicRed, starGold],
    stops: [0.0, 0.55, 1.0],
  );

  // Adaptive Apple Liquid Glass tokens (Light & Dark aware)
  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color glassCanvas(BuildContext context) => Colors.transparent;

  static Color glassSurface(BuildContext context) =>
      isDark(context) ? const Color(0x22FFFFFF) : const Color(0xBDFFFFFF);

  static Color glassSubtle(BuildContext context) =>
      isDark(context) ? const Color(0x16FFFFFF) : const Color(0x78FFFFFF);

  static Color glassBorder(BuildContext context) =>
      isDark(context) ? const Color(0x26FFFFFF) : const Color(0x220F172A);

  static Color fgPrimary(BuildContext context) =>
      isDark(context) ? const Color(0xFFF3F6FC) : const Color(0xFF101828);

  static Color fgSecondary(BuildContext context) =>
      isDark(context) ? const Color(0xFFB4C0D4) : const Color(0xFF475467);

  static Color fgMuted(BuildContext context) =>
      isDark(context) ? const Color(0xFF7D8AA3) : const Color(0xFF667085);

  static ClassificationStyle classificationStyle(String label) {
    final norm = label.trim().toUpperCase();
    if (norm.contains('CÔNG KHAI') || norm == 'PUBLIC') {
      return const ClassificationStyle(
        label: 'CÔNG KHAI',
        fg: emerald,
        bg: emeraldSoft,
        border: Color(0x59059669),
      );
    }
    if (norm.contains('HẠN CHẾ') || norm == 'RESTRICTED') {
      return const ClassificationStyle(
        label: 'HẠN CHẾ',
        fg: amber,
        bg: amberSoft,
        border: Color(0x59D97706),
      );
    }
    if (norm.contains('MẬT') || norm == 'SECRET') {
      return const ClassificationStyle(
        label: 'MẬT',
        fg: civicRed,
        bg: civicRedSoft,
        border: Color(0x4DE31837),
      );
    }
    return const ClassificationStyle(
      label: 'NỘI BỘ',
      fg: mobiBlue,
      bg: mobiBlueSoft,
      border: Color(0x400060AF),
    );
  }
}

class ClassificationStyle {
  const ClassificationStyle({
    required this.label,
    required this.fg,
    required this.bg,
    required this.border,
  });

  final String label;
  final Color fg;
  final Color bg;
  final Color border;
}
