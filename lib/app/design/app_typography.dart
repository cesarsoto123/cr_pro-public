import 'package:flutter/material.dart';

/// CRpro type system.
///
/// Archivo carries display text and numbers; Inter carries reading and UI text.
/// Both are bundled as variable fonts, so weights are declared through
/// [FontVariation] (`wght`) with [TextStyle.fontWeight] as a fallback.
abstract final class AppTypography {
  static const String displayFamily = 'Archivo';
  static const String textFamily = 'Inter';

  /// 40 / 800 — hero and week numbers.
  static const TextStyle display = TextStyle(
    fontFamily: displayFamily,
    fontSize: 40,
    height: 1.0,
    fontWeight: FontWeight.w800,
    fontVariations: [FontVariation('wght', 800)],
  );

  /// 28 / 700, -0.02em — screen titles.
  static const TextStyle headline = TextStyle(
    fontFamily: displayFamily,
    fontSize: 28,
    fontWeight: FontWeight.w700,
    fontVariations: [FontVariation('wght', 700)],
    letterSpacing: -0.56,
  );

  /// 20 / 700 — card and section titles.
  static const TextStyle title = TextStyle(
    fontFamily: displayFamily,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    fontVariations: [FontVariation('wght', 700)],
  );

  /// 32 / 800, tabular — sessions, improvements, weight.
  static const TextStyle stat = TextStyle(
    fontFamily: displayFamily,
    fontSize: 32,
    height: 1.05,
    fontWeight: FontWeight.w800,
    fontVariations: [FontVariation('wght', 800)],
    fontFeatures: [FontFeature.tabularFigures()],
  );

  /// 28 / 800, tabular — weight × reps rows.
  static const TextStyle numeral = TextStyle(
    fontFamily: displayFamily,
    fontSize: 28,
    fontWeight: FontWeight.w800,
    fontVariations: [FontVariation('wght', 800)],
    fontFeatures: [FontFeature.tabularFigures()],
  );

  /// 16 / 400, 1.45 — paragraphs.
  static const TextStyle body = TextStyle(
    fontFamily: textFamily,
    fontSize: 16,
    height: 1.45,
    fontWeight: FontWeight.w400,
    fontVariations: [FontVariation('wght', 400)],
  );

  /// 14 / 400, 1.4 — subtitles and metadata.
  static const TextStyle secondary = TextStyle(
    fontFamily: textFamily,
    fontSize: 14,
    height: 1.4,
    fontWeight: FontWeight.w400,
    fontVariations: [FontVariation('wght', 400)],
  );

  /// 12 / 400, 1.3 — helper text, dates, units.
  static const TextStyle caption = TextStyle(
    fontFamily: textFamily,
    fontSize: 12,
    height: 1.3,
    fontWeight: FontWeight.w400,
    fontVariations: [FontVariation('wght', 400)],
  );

  /// 11 / 700, +0.12em — eyebrows and labels.
  static const TextStyle label = TextStyle(
    fontFamily: textFamily,
    fontSize: 11,
    fontWeight: FontWeight.w700,
    fontVariations: [FontVariation('wght', 700)],
    letterSpacing: 1.32,
  );

  /// 15 / 600 — buttons.
  static const TextStyle button = TextStyle(
    fontFamily: textFamily,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    fontVariations: [FontVariation('wght', 600)],
  );

  /// 10 / 600 — bottom navigation destinations.
  static const TextStyle nav = TextStyle(
    fontFamily: textFamily,
    fontSize: 10,
    fontWeight: FontWeight.w600,
    fontVariations: [FontVariation('wght', 600)],
  );

  static const TextTheme textTheme = TextTheme(
    displayLarge: display,
    displayMedium: TextStyle(
      fontFamily: displayFamily,
      fontSize: 36,
      height: 1.0,
      fontWeight: FontWeight.w800,
      fontVariations: [FontVariation('wght', 800)],
    ),
    displaySmall: stat,
    headlineLarge: headline,
    headlineMedium: TextStyle(
      fontFamily: displayFamily,
      fontSize: 24,
      fontWeight: FontWeight.w700,
      fontVariations: [FontVariation('wght', 700)],
      letterSpacing: -0.48,
    ),
    headlineSmall: title,
    titleLarge: title,
    titleMedium: TextStyle(
      fontFamily: displayFamily,
      fontSize: 16,
      fontWeight: FontWeight.w700,
      fontVariations: [FontVariation('wght', 700)],
    ),
    titleSmall: TextStyle(
      fontFamily: textFamily,
      fontSize: 14,
      fontWeight: FontWeight.w600,
      fontVariations: [FontVariation('wght', 600)],
    ),
    bodyLarge: body,
    bodyMedium: secondary,
    bodySmall: caption,
    labelLarge: button,
    labelMedium: nav,
    labelSmall: label,
  );
}
