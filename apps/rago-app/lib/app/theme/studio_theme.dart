import 'package:flutter/material.dart';
import 'studio_tokens.dart';

/// Apple Liquid Glass × Civic Sovereign (MobiFone × Bộ Công an) Theme System.
/// Supports both Light Liquid Glass and Dark Liquid Glass with zero input hover flicker.
abstract final class StudioTheme {
  static const String uiFont = 'Inter';
  static const String monoFont = 'JetBrains Mono';

  static TextStyle mono({
    double size = 12,
    FontWeight weight = FontWeight.w500,
    Color? color,
    double? height,
  }) {
    return TextStyle(
      fontFamily: monoFont,
      fontFamilyFallback: const ['SF Mono', 'Menlo', 'Consolas', 'monospace'],
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
    );
  }

  static ThemeData light() {
    const scheme = ColorScheme.light(
      primary: StudioTokens.mobiBlue,
      onPrimary: Colors.white,
      primaryContainer: StudioTokens.mobiBlueSoft,
      onPrimaryContainer: StudioTokens.mobiBlueDark,
      secondary: StudioTokens.piiViolet,
      onSecondary: Colors.white,
      secondaryContainer: StudioTokens.piiVioletSoft,
      error: StudioTokens.civicRed,
      onError: Colors.white,
      surface: Color(0xCCFFFFFF),
      onSurface: Color(0xFF101828),
      outline: Color(0x260F172A),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor: Colors.transparent,
      fontFamily: uiFont,
      fontFamilyFallback: const [
        '-apple-system',
        'SF Pro Text',
        'Segoe UI',
        'Roboto',
        'sans-serif',
      ],
      dividerColor: const Color(0x180F172A),
      dividerTheme: const DividerThemeData(
        color: Color(0x180F172A),
        thickness: 1,
        space: 1,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: const Color(0xB8FFFFFF),
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(StudioTokens.radiusCard),
          side: const BorderSide(color: Color(0xB8FFFFFF), width: 1),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: const Color(0xEBFFFFFF),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: Colors.white, width: 1.2),
        ),
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: StudioTokens.mobiBlue,
        selectionColor: Color(0x330060AF),
        selectionHandleColor: StudioTokens.mobiBlue,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xB5FFFFFF),
        hoverColor: Colors.transparent,
        focusColor: Colors.transparent,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0x240F172A)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0x240F172A)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: StudioTokens.mobiBlue, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: StudioTokens.mobiBlue,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
          textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFF101828),
          backgroundColor: const Color(0x99FFFFFF),
          side: const BorderSide(color: Color(0x330F172A)),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
          textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: const Color(0x99FFFFFF),
        selectedColor: const Color(0x260060AF),
        side: const BorderSide(color: Color(0x220F172A)),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999),
        ),
        labelStyle: const TextStyle(fontSize: 12, color: Color(0xFF101828)),
      ),
    );
  }

  static ThemeData dark() {
    const scheme = ColorScheme.dark(
      primary: Color(0xFF4DA3FF),
      onPrimary: Color(0xFF061529),
      primaryContainer: Color(0x334DA3FF),
      onPrimaryContainer: Color(0xFFB5DAFF),
      secondary: Color(0xFFB896FF),
      onSecondary: Color(0xFF14092A),
      secondaryContainer: Color(0x33B896FF),
      error: Color(0xFFFF5A70),
      onError: Colors.white,
      surface: Color(0xB8141C2E),
      onSurface: Color(0xFFF3F6FC),
      outline: Color(0x2BFFFFFF),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: Colors.transparent,
      fontFamily: uiFont,
      fontFamilyFallback: const [
        '-apple-system',
        'SF Pro Text',
        'Segoe UI',
        'Roboto',
        'sans-serif',
      ],
      dividerColor: const Color(0x1EFFFFFF),
      dividerTheme: const DividerThemeData(
        color: Color(0x1EFFFFFF),
        thickness: 1,
        space: 1,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: const Color(0x24FFFFFF),
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(StudioTokens.radiusCard),
          side: const BorderSide(color: Color(0x29FFFFFF), width: 1),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: const Color(0xE6131B2E),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: Color(0x38FFFFFF), width: 1),
        ),
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: Color(0xFF4DA3FF),
        selectionColor: Color(0x444DA3FF),
        selectionHandleColor: Color(0xFF4DA3FF),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0x24FFFFFF),
        hoverColor: Colors.transparent,
        focusColor: Colors.transparent,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0x2BFFFFFF)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0x2BFFFFFF)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF4DA3FF), width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0xFF2B83F6),
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
          textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFFF3F6FC),
          backgroundColor: const Color(0x1CFFFFFF),
          side: const BorderSide(color: Color(0x33FFFFFF)),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
          textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: const Color(0x1EFFFFFF),
        selectedColor: const Color(0x402B83F6),
        side: const BorderSide(color: Color(0x2BFFFFFF)),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999),
        ),
        labelStyle: const TextStyle(fontSize: 12, color: Color(0xFFF3F6FC)),
      ),
    );
  }
}
