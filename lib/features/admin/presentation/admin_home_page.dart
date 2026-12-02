import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/design/app_colors.dart';
import '../../../app/design/app_spacing.dart';
import '../../../app/design/app_typography.dart';
import '../../../app/session_actions.dart';
import '../../../core/widgets/app_card.dart';

class AdminHomePage extends StatelessWidget {
  const AdminHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('CRpro Admin'),
        actions: const [SessionActions()],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Text(
            'Herramientas',
            style: AppTypography.headline.copyWith(color: AppColors.text),
          ),
          const SizedBox(height: 4),
          Text(
            'El entrenamiento personal vive en Hoy; aquí quedan las tareas de '
            'administración.',
            style: AppTypography.secondary.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _AdminCard(
            icon: Icons.play_circle_outline,
            title: 'Mi entrenamiento',
            subtitle: 'Vuelve a tu rutina personal.',
            onTap: () => context.push('/home'),
          ),
          const SizedBox(height: AppSpacing.xs),
          _AdminCard(
            icon: Icons.fitness_center,
            title: 'Taller de ejercicios',
            subtitle: 'Crea, corrige y desactiva ejercicios base.',
            onTap: () => context.push('/admin/exercises'),
          ),
          const SizedBox(height: AppSpacing.xs),
          _AdminCard(
            icon: Icons.people_outline,
            title: 'Usuarios y roles',
            subtitle: 'Gestiona roles, suspensiones y vínculos coach-cliente.',
            onTap: () => context.push('/admin/users'),
          ),
        ],
      ),
    );
  }
}

class _AdminCard extends StatelessWidget {
  const _AdminCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 14,
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.sky.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(AppRadii.control),
            ),
            child: Icon(icon, size: 20, color: AppColors.sky),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.body.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    fontVariations: const [FontVariation('wght', 600)],
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.chevron_right_rounded,
            size: 20,
            color: AppColors.textTertiary,
          ),
        ],
      ),
    );
  }
}
