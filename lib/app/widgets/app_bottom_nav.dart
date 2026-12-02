import 'package:flutter/material.dart';

import '../design/app_colors.dart';
import '../design/app_motion.dart';
import '../design/app_spacing.dart';
import '../design/app_typography.dart';

/// Five-destination bottom navigation with a raised central "Entrenar" action.
///
/// [selectedIndex] uses the app-level indices: 0 Hoy, 1 Progreso, 3 Rutinas and
/// 4 Perfil. The central destination (2) never becomes selected; tapping it
/// opens the training module through [onTrain].
///
/// The bar keeps the 64 px spec height. At extreme text scaling (2x) the nav
/// labels may clip; the responsive shell in the next plan owns that limit.
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.onTrain,
    this.hasActiveSession = false,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final VoidCallback onTrain;
  final bool hasActiveSession;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.bgElevated.withValues(alpha: 0.96),
        border: const Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _NavDestination(
                  id: 'home',
                  label: 'Hoy',
                  icon: Icons.home_outlined,
                  index: 0,
                  selected: selectedIndex == 0,
                  onDestinationSelected: onDestinationSelected,
                ),
              ),
              Expanded(
                child: _NavDestination(
                  id: 'progress',
                  label: 'Progreso',
                  icon: Icons.insights_outlined,
                  index: 1,
                  selected: selectedIndex == 1,
                  onDestinationSelected: onDestinationSelected,
                ),
              ),
              Expanded(
                child: _TrainButton(
                  hasActiveSession: hasActiveSession,
                  onTrain: onTrain,
                ),
              ),
              Expanded(
                child: _NavDestination(
                  id: 'routines',
                  label: 'Rutinas',
                  icon: Icons.view_list_outlined,
                  index: 3,
                  selected: selectedIndex == 3,
                  onDestinationSelected: onDestinationSelected,
                ),
              ),
              Expanded(
                child: _NavDestination(
                  id: 'profile',
                  label: 'Perfil',
                  icon: Icons.person_outline,
                  index: 4,
                  selected: selectedIndex == 4,
                  onDestinationSelected: onDestinationSelected,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavDestination extends StatelessWidget {
  const _NavDestination({
    required this.id,
    required this.label,
    required this.icon,
    required this.index,
    required this.selected,
    required this.onDestinationSelected,
  });

  final String id;
  final String label;
  final IconData icon;
  final int index;
  final bool selected;
  final ValueChanged<int> onDestinationSelected;

  @override
  Widget build(BuildContext context) {
    final labelColor = selected ? AppColors.sky : AppColors.textSecondary;
    final iconColor = selected ? AppColors.sky : AppColors.textTertiary;

    return Semantics(
      key: Key('app_nav_$id'),
      button: true,
      focusable: true,
      selected: selected,
      label: label,
      onTap: () => onDestinationSelected(index),
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkResponse(
          onTap: () => onDestinationSelected(index),
          containedInkWell: true,
          highlightColor: AppColors.sky.withValues(alpha: 0.06),
          splashColor: AppColors.sky.withValues(alpha: 0.08),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 22, color: iconColor),
              const SizedBox(height: 3),
              Text(label, style: AppTypography.nav.copyWith(color: labelColor)),
              const SizedBox(height: 3),
              AnimatedContainer(
                key: selected ? Key('app_nav_${id}_active') : null,
                duration: AppMotion.fast,
                curve: AppMotion.standard,
                width: 4,
                height: 4,
                decoration: BoxDecoration(
                  color: selected ? AppColors.sky : Colors.transparent,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TrainButton extends StatelessWidget {
  const _TrainButton({required this.hasActiveSession, required this.onTrain});

  final bool hasActiveSession;
  final VoidCallback onTrain;

  @override
  Widget build(BuildContext context) {
    final onPrimary = Theme.of(context).colorScheme.onPrimary;

    return Semantics(
      key: const Key('app_nav_train'),
      button: true,
      focusable: true,
      label: hasActiveSession ? 'Reanudar entrenamiento' : 'Entrenar',
      onTap: onTrain,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkResponse(
          onTap: onTrain,
          containedInkWell: true,
          highlightColor: AppColors.sky.withValues(alpha: 0.06),
          splashColor: AppColors.sky.withValues(alpha: 0.08),
          child: Center(
            child: Transform.translate(
              offset: const Offset(0, -8),
              child: OverflowBox(
                maxHeight: 80,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 52,
                      height: 52,
                      child: DecoratedBox(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [AppColors.sky, AppColors.violet],
                          ),
                          shape: BoxShape.circle,
                          boxShadow: AppElevation.navShadow,
                        ),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Icon(
                              Icons.fitness_center_rounded,
                              size: 24,
                              color: onPrimary,
                            ),
                            if (hasActiveSession)
                              Positioned(
                                top: 8,
                                right: 8,
                                child: Container(
                                  key: const Key('app_nav_train_active'),
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: AppColors.text,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: onPrimary,
                                      width: 1.5,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Entrenar',
                      style: AppTypography.nav.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
