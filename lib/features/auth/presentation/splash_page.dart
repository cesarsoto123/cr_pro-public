import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/design/app_colors.dart';
import '../../../app/design/app_spacing.dart';
import '../../../app/design/app_typography.dart';
import '../../../app/widgets/app_wordmark.dart';
import 'widgets/auth_background.dart';

/// Boot surface: dark aurora and the wordmark while the session resolves.
class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        key: const Key('splash_screen'),
        backgroundColor: AppColors.bg,
        body: AuthBackground(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const AppWordmark(fontSize: 44),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Asciende cada semana.',
                  style: AppTypography.secondary.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.sky,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
