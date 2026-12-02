import 'package:flutter/material.dart';

import '../design/app_colors.dart';
import '../design/app_spacing.dart';
import '../design/app_typography.dart';
import 'app_account_avatar.dart';
import 'app_wordmark.dart';

/// 88 px navigation rail for expanded layouts.
class AppNavRail extends StatelessWidget {
  const AppNavRail({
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
    return Container(
      width: 88,
      decoration: const BoxDecoration(
        color: AppColors.bgElevated,
        border: Border(right: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: AppSpacing.md),
            const AppWordmark(fontSize: 16),
            const SizedBox(height: AppSpacing.lg),
            _RailDestination(
              id: 'home',
              label: 'Hoy',
              icon: Icons.home_outlined,
              index: 0,
              selected: selectedIndex == 0,
              onDestinationSelected: onDestinationSelected,
            ),
            _RailDestination(
              id: 'progress',
              label: 'Progreso',
              icon: Icons.insights_outlined,
              index: 1,
              selected: selectedIndex == 1,
              onDestinationSelected: onDestinationSelected,
            ),
            _RailTrain(hasActiveSession: hasActiveSession, onTrain: onTrain),
            _RailDestination(
              id: 'routines',
              label: 'Rutinas',
              icon: Icons.view_list_outlined,
              index: 3,
              selected: selectedIndex == 3,
              onDestinationSelected: onDestinationSelected,
            ),
            _RailDestination(
              id: 'profile',
              label: 'Perfil',
              icon: Icons.person_outline,
              index: 4,
              selected: selectedIndex == 4,
              onDestinationSelected: onDestinationSelected,
            ),
            const Spacer(),
            const AppAccountAvatar(),
            const SizedBox(height: AppSpacing.md),
          ],
        ),
      ),
    );
  }
}

class _RailDestination extends StatelessWidget {
  const _RailDestination({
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
    final color = selected ? AppColors.sky : AppColors.textSecondary;

    return Semantics(
      key: Key('app_rail_$id'),
      button: true,
      focusable: true,
      selected: selected,
      label: label,
      onTap: () => onDestinationSelected(index),
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => onDestinationSelected(index),
          child: SizedBox(
            width: 88,
            height: 62,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 22, color: color),
                const SizedBox(height: 3),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.nav.copyWith(color: color),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RailTrain extends StatelessWidget {
  const _RailTrain({required this.hasActiveSession, required this.onTrain});

  final bool hasActiveSession;
  final VoidCallback onTrain;

  @override
  Widget build(BuildContext context) {
    final onPrimary = Theme.of(context).colorScheme.onPrimary;

    return Semantics(
      key: const Key('app_rail_train'),
      button: true,
      focusable: true,
      label: hasActiveSession ? 'Reanudar entrenamiento' : 'Entrenar',
      onTap: onTrain,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTrain,
          child: SizedBox(
            width: 88,
            height: 66,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [AppColors.sky, AppColors.violet],
                        ),
                        shape: BoxShape.circle,
                        boxShadow: AppElevation.navShadow,
                      ),
                      child: Icon(
                        Icons.fitness_center_rounded,
                        size: 22,
                        color: onPrimary,
                      ),
                    ),
                    if (hasActiveSession)
                      Positioned(
                        top: 2,
                        right: 2,
                        child: Container(
                          key: const Key('app_rail_train_active'),
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: AppColors.text,
                            shape: BoxShape.circle,
                            border: Border.all(color: onPrimary, width: 1.5),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 3),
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
    );
  }
}
