import 'package:flutter/material.dart';

import '../../../../app/design/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_empty_state.dart';

/// First-run home content: no completed sessions yet.
///
/// With templates, the primary action starts the suggested routine. Without
/// templates, the screen offers creating a routine or starting an empty
/// freestyle session instead of a dead "Empezar".
class HomeEmptyState extends StatelessWidget {
  const HomeEmptyState({
    super.key,
    required this.hasTemplates,
    required this.onStart,
    required this.onCreate,
    required this.onFreestyle,
  });

  final bool hasTemplates;
  final VoidCallback onStart;
  final VoidCallback onCreate;
  final VoidCallback onFreestyle;

  @override
  Widget build(BuildContext context) {
    return AppEmptyState(
      title: 'Tu primer entrenamiento',
      body:
          'Registra tu primera sesión y empieza a ver tus mejoras semana a '
          'semana.',
      action: Column(
        mainAxisSize: MainAxisSize.min,
        children: hasTemplates
            ? [
                SizedBox(
                  width: double.infinity,
                  child: AppPrimaryButton(
                    key: const Key('home_empty_start'),
                    label: 'Empezar',
                    icon: Icons.play_arrow_rounded,
                    onPressed: onStart,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                SizedBox(
                  width: double.infinity,
                  child: AppSecondaryButton(
                    key: const Key('home_empty_create'),
                    label: 'Crear rutina',
                    onPressed: onCreate,
                  ),
                ),
              ]
            : [
                SizedBox(
                  width: double.infinity,
                  child: AppPrimaryButton(
                    key: const Key('home_empty_create'),
                    label: 'Crear rutina',
                    icon: Icons.add_rounded,
                    onPressed: onCreate,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                SizedBox(
                  width: double.infinity,
                  child: AppSecondaryButton(
                    key: const Key('home_empty_freestyle'),
                    label: 'Sesión vacía',
                    onPressed: onFreestyle,
                  ),
                ),
              ],
      ),
    );
  }
}
