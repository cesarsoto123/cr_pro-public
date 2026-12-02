import 'package:flutter/material.dart';

/// CRpro color tokens — "Ascenso Nocturno".
///
/// Dark-only palette. Never use pure black for surfaces; depth comes from
/// tone and borders, not from shadows.
abstract final class AppColors {
  static const Color bg = Color(0xFF070912);
  static const Color bgElevated = Color(0xFF0B0F1E);
  static const Color surface = Color(0xFF11162A);
  static const Color surfaceHigh = Color(0xFF171D35);
  static const Color border = Color.fromRGBO(255, 255, 255, 0.10);
  static const Color borderStrong = Color.fromRGBO(255, 255, 255, 0.16);
  static const Color text = Color(0xFFF2F1FF);
  static const Color textSecondary = Color(0xFFA7ACC6);
  static const Color textTertiary = Color(0xFF6F7590);
  static const Color sky = Color(0xFF82D8FF);
  static const Color violet = Color(0xFFB79CFF);
  static const Color record = Color(0xFFFFC96B);
  static const Color reps = Color(0xFF9BE8C0);
  static const Color error = Color(0xFFFF8A8A);
  static const Color warning = Color(0xFFFFB86B);
  static const Color disabled = Color(0xFF2A3048);
}
