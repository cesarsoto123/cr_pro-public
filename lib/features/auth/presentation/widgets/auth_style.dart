import 'package:flutter/material.dart';

import '../../../../app/design/app_colors.dart';
import '../../../../app/design/app_spacing.dart';
import '../../../../app/design/app_typography.dart';

/// Visual tokens for the dark auth surfaces.
///
/// Auth follows the same Archivo/Inter voice and color tokens as the rest of
/// the app; only the layout is tailored to a full-screen sign-in flow.
abstract final class AuthStyle {
  static const Color gradientTop = AppColors.sky;
  static const Color gradientBottom = AppColors.violet;

  static const Color fieldFill = Color(0xB811162A);
  static const Color fieldBorder = Color(0x2EFFFFFF);

  static const Color ink = AppColors.text;
  static const Color softWhite = AppColors.textSecondary;
  static const Color hintInk = AppColors.textTertiary;
  static const Color eyeInk = AppColors.textSecondary;
  static const Color buttonInk = Color(0xFF06101A);

  static const Color errorInk = AppColors.error;
  static const Color infoInk = AppColors.sky;
  static const Color messageFill = AppColors.surfaceHigh;

  static const double horizontalPadding = 24;
  static const double maxContentWidth = 368;
  static const double maxSplitCardWidth = 460;
  static const double splitBreakpoint = 1000;
  static const double fieldRadius = AppRadii.control;
  static const double buttonHeight = 52;

  static const LinearGradient gradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[gradientTop, gradientBottom],
  );

  static final TextStyle title = AppTypography.display.copyWith(
    fontSize: 46,
    color: ink,
  );

  static final TextStyle screenTitle = AppTypography.headline.copyWith(
    fontSize: 28,
    color: ink,
  );

  static final TextStyle subtitle = AppTypography.body.copyWith(
    fontSize: 17,
    color: softWhite,
  );

  static final TextStyle smallSubtitle = AppTypography.secondary.copyWith(
    color: softWhite,
  );

  static final TextStyle fieldText = AppTypography.body.copyWith(
    fontSize: 16,
    color: ink,
  );

  static final TextStyle hintText = AppTypography.body.copyWith(
    fontSize: 16,
    color: hintInk,
  );

  static final TextStyle floatingLabel = AppTypography.caption.copyWith(
    color: AppColors.sky,
  );

  static final TextStyle fieldError = AppTypography.caption.copyWith(
    color: errorInk,
  );

  static final TextStyle buttonText = AppTypography.button.copyWith(
    color: buttonInk,
  );

  static final TextStyle linkText = AppTypography.secondary.copyWith(
    color: AppColors.sky,
    fontWeight: FontWeight.w600,
    fontVariations: const [FontVariation('wght', 600)],
  );

  static final TextStyle dividerText = AppTypography.caption.copyWith(
    color: hintInk,
  );

  static final TextStyle footerText = AppTypography.secondary.copyWith(
    color: softWhite,
  );

  static final TextStyle footerAction = AppTypography.secondary.copyWith(
    color: AppColors.sky,
    fontWeight: FontWeight.w600,
    fontVariations: const [FontVariation('wght', 600)],
  );
}
