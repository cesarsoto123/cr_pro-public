import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../design/app_colors.dart';
import '../design/app_spacing.dart';
import '../design/app_typography.dart';
import 'app_account_avatar.dart';
import 'app_wordmark.dart';

/// Desktop/tablet top bar: wordmark, primary tabs, Entrenar CTA and avatar.
class AppTopBar extends AppBar {
  AppTopBar({
    super.key,
    required int selectedIndex,
    required ValueChanged<int> onDestinationSelected,
    required VoidCallback onTrain,
    bool hasActiveSession = false,
  }) : super(
         automaticallyImplyLeading: false,
         backgroundColor: AppColors.bg,
         foregroundColor: AppColors.text,
         surfaceTintColor: Colors.transparent,
         elevation: 0,
         scrolledUnderElevation: 0,
         toolbarHeight: 64,
         titleSpacing: 20,
         systemOverlayStyle: SystemUiOverlayStyle.light,
         title: Row(
           mainAxisSize: MainAxisSize.min,
           children: [
             const AppWordmark(fontSize: 20),
             const SizedBox(width: 28),
             _TopTab(
               id: 'home',
               label: 'Hoy',
               index: 0,
               selected: selectedIndex == 0,
               onDestinationSelected: onDestinationSelected,
             ),
             _TopTab(
               id: 'progress',
               label: 'Progreso',
               index: 1,
               selected: selectedIndex == 1,
               onDestinationSelected: onDestinationSelected,
             ),
             _TopTab(
               id: 'routines',
               label: 'Rutinas',
               index: 3,
               selected: selectedIndex == 3,
               onDestinationSelected: onDestinationSelected,
             ),
           ],
         ),
         actions: [
           _TopTrainCta(hasActiveSession: hasActiveSession, onTrain: onTrain),
           const SizedBox(width: AppSpacing.sm),
           const AppAccountAvatar(),
           const SizedBox(width: AppSpacing.sm),
         ],
         bottom: PreferredSize(
           preferredSize: const Size.fromHeight(1),
           child: Container(height: 1, color: AppColors.border),
         ),
       );
}

class _TopTab extends StatelessWidget {
  const _TopTab({
    required this.id,
    required this.label,
    required this.index,
    required this.selected,
    required this.onDestinationSelected,
  });

  final String id;
  final String label;
  final int index;
  final bool selected;
  final ValueChanged<int> onDestinationSelected;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      child: TextButton(
        key: Key('app_top_tab_$id'),
        onPressed: () => onDestinationSelected(index),
        style: TextButton.styleFrom(
          foregroundColor: selected ? AppColors.sky : AppColors.textSecondary,
          minimumSize: const Size(44, 44),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          textStyle: AppTypography.secondary.copyWith(
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
        child: Text(label),
      ),
    );
  }
}

class _TopTrainCta extends StatelessWidget {
  const _TopTrainCta({required this.hasActiveSession, required this.onTrain});

  final bool hasActiveSession;
  final VoidCallback onTrain;

  @override
  Widget build(BuildContext context) {
    final onPrimary = Theme.of(context).colorScheme.onPrimary;

    return Semantics(
      key: const Key('app_top_train'),
      button: true,
      focusable: true,
      label: hasActiveSession ? 'Reanudar entrenamiento' : 'Entrenar',
      onTap: onTrain,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTrain,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.sky, AppColors.violet],
              ),
              borderRadius: BorderRadius.all(Radius.circular(AppRadii.pill)),
            ),
            alignment: Alignment.center,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.fitness_center_rounded, size: 16, color: onPrimary),
                const SizedBox(width: 6),
                Text(
                  'Entrenar',
                  style: AppTypography.button.copyWith(
                    fontSize: 12,
                    color: onPrimary,
                  ),
                ),
                if (hasActiveSession) ...[
                  const SizedBox(width: 6),
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: AppColors.text,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
