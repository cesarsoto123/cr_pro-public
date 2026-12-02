import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_info.dart';
import '../../../app/design/app_colors.dart';
import '../../../app/design/app_spacing.dart';
import '../../../app/design/app_typography.dart';
import '../../../app/widgets/app_shell.dart';
import '../../../app/widgets/app_wordmark.dart';
import '../../../core/result/result.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_chip.dart';
import '../../../core/widgets/app_logo.dart';
import '../../auth/domain/auth_validators.dart';
import '../../auth/domain/user_profile.dart';
import '../../auth/domain/user_role.dart';
import '../../auth/domain/weight_unit.dart';
import '../../auth/presentation/session_controller.dart';
import '../../workout/presentation/workout_controller.dart';
import '../../workout/presentation/workout_start.dart';
import 'widgets/profile_header.dart';

class ProfilePage extends ConsumerStatefulWidget {
  const ProfilePage({super.key});

  @override
  ConsumerState<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends ConsumerState<ProfilePage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late WeightUnit _unit;
  late int _weeklyGoal;

  bool _profileInitialized = false;
  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final profile = ref.read(sessionProvider).profile;
    _nameController = TextEditingController(text: profile?.displayName ?? '');
    _unit = profile?.preferredUnit ?? WeightUnit.lb;
    _weeklyGoal = profile?.weeklyGoal ?? 4;
    _profileInitialized = profile != null;
  }

  void _initializeFromProfile(UserProfile profile) {
    _profileInitialized = true;
    _nameController.text = profile.displayName;
    _unit = profile.preferredUnit;
    _weeklyGoal = profile.weeklyGoal;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) {
      return;
    }

    setState(() {
      _isSaving = true;
      _error = null;
    });

    final result = await ref
        .read(sessionProvider.notifier)
        .updateProfile(
          displayName: _nameController.text,
          preferredUnit: _unit,
          weeklyGoal: _weeklyGoal,
        );

    if (!mounted) {
      return;
    }

    setState(() {
      _isSaving = false;
      if (result is Failure<UserProfile>) {
        _error = result.error.message;
      }
    });

    if (result is Ok<UserProfile>) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Perfil actualizado.')));
    }
  }

  void _goToTab(int index) {
    switch (index) {
      case 0:
        context.go('/home');
        return;
      case 1:
        context.go('/progress');
        return;
      case 3:
        context.go('/templates');
        return;
      case 4:
        return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(sessionProvider).profile;
    final activeSession = ref.watch(workoutProvider).value;

    Widget shell(Widget child) {
      return AppShell(
        selectedIndex: 4,
        hasActiveSession: activeSession != null,
        onTrain: () => openTrainModule(context, ref),
        onDestinationSelected: _goToTab,
        child: child,
      );
    }

    if (profile == null) {
      return shell(
        const Center(child: CircularProgressIndicator(color: AppColors.sky)),
      );
    }

    if (!_profileInitialized) {
      _initializeFromProfile(profile);
    }

    final isAdmin = profile.role == UserRole.admin;

    return shell(
      SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ProfileHeader(profile: profile),
                  const SizedBox(height: AppSpacing.md),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const _SectionLabel('CUENTA'),
                        const SizedBox(height: AppSpacing.sm),
                        TextFormField(
                          key: const Key('profile_name'),
                          controller: _nameController,
                          textInputAction: TextInputAction.done,
                          style: AppTypography.body.copyWith(
                            color: AppColors.text,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Nombre visible',
                            prefixIcon: Icon(Icons.person_outline),
                          ),
                          validator: AuthValidators.displayName,
                          onFieldSubmitted: (_) {
                            if (!_isSaving) {
                              _save();
                            }
                          },
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Tu correo y tu rol se gestionan desde tu cuenta.',
                          style: AppTypography.caption.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const _SectionLabel('PREFERENCIAS'),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'Unidad preferida',
                          style: AppTypography.title.copyWith(
                            fontSize: 15,
                            color: AppColors.text,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Row(
                          children: [
                            AppChip(
                              key: const Key('profile_unit_kg'),
                              label: 'kg',
                              selected: _unit == WeightUnit.kg,
                              onTap: _isSaving
                                  ? null
                                  : () => setState(() => _unit = WeightUnit.kg),
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            AppChip(
                              key: const Key('profile_unit_lb'),
                              label: 'lb',
                              selected: _unit == WeightUnit.lb,
                              onTap: _isSaving
                                  ? null
                                  : () => setState(() => _unit = WeightUnit.lb),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'El backend guarda siempre en kg; la unidad solo '
                          'cambia la forma de mostrarla.',
                          style: AppTypography.caption.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(
                            vertical: AppSpacing.md,
                          ),
                          child: Divider(height: 1),
                        ),
                        Text(
                          'Meta semanal',
                          style: AppTypography.title.copyWith(
                            fontSize: 15,
                            color: AppColors.text,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Container(
                          key: const Key('profile_weekly_goal'),
                          decoration: BoxDecoration(
                            color: AppColors.bgElevated,
                            borderRadius: BorderRadius.circular(
                              AppRadii.control,
                            ),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            children: [
                              IconButton(
                                key: const Key('profile_weekly_goal_decrease'),
                                tooltip: 'Menos días',
                                onPressed: _isSaving || _weeklyGoal <= 1
                                    ? null
                                    : () => setState(() => _weeklyGoal--),
                                icon: const Icon(Icons.remove_rounded),
                                color: AppColors.sky,
                              ),
                              Expanded(
                                child: Text(
                                  '$_weeklyGoal '
                                  '${_weeklyGoal == 1 ? 'entreno' : 'entrenos'} '
                                  'por semana',
                                  textAlign: TextAlign.center,
                                  style: AppTypography.title.copyWith(
                                    fontSize: 17,
                                    color: AppColors.text,
                                  ),
                                ),
                              ),
                              IconButton(
                                key: const Key('profile_weekly_goal_increase'),
                                tooltip: 'Más días',
                                onPressed: _isSaving || _weeklyGoal >= 7
                                    ? null
                                    : () => setState(() => _weeklyGoal++),
                                icon: const Icon(Icons.add_rounded),
                                color: AppColors.sky,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Elige entre 1 y 7 días. La home usa esta meta para '
                          'medir tu semana.',
                          style: AppTypography.caption.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      _error!,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.error,
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  AppPrimaryButton(
                    key: const Key('profile_save'),
                    onPressed: _isSaving ? null : _save,
                    loading: _isSaving,
                    label: 'Guardar cambios',
                  ),
                  if (isAdmin) ...[
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      'Herramientas',
                      style: AppTypography.title.copyWith(
                        fontSize: 18,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    AppCard(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.xs,
                      ),
                      child: Column(
                        children: [
                          _AdminRow(
                            key: const Key('profile_workshop'),
                            icon: Icons.build_outlined,
                            label: 'Taller de ejercicios',
                            caption: 'Catálogo global de ejercicios.',
                            onTap: () => context.push('/admin/exercises'),
                          ),
                          const Divider(height: 1),
                          _AdminRow(
                            key: const Key('profile_users'),
                            icon: Icons.group_outlined,
                            label: 'Usuarios y roles',
                            caption:
                                'Avanzado · herramienta heredada, fuera del '
                                'flujo personal.',
                            onTap: () => context.push('/admin/users'),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  AppCard(
                    key: const Key('profile_about'),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const AppWordmark(fontSize: 20),
                            const Spacer(),
                            const AppLogo(height: 32, borderRadius: 8),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          'Versión ${AppInfo.version} · CR SUPPS',
                          style: AppTypography.caption.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Tu progreso, semana a semana.',
                          style: AppTypography.caption.copyWith(
                            color: AppColors.textTertiary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppSecondaryButton(
                    key: const Key('profile_signout'),
                    onPressed: _isSaving
                        ? null
                        : () async {
                            await ref.read(sessionProvider.notifier).signOut();
                          },
                    icon: Icons.logout_outlined,
                    label: 'Cerrar sesión',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: AppTypography.label.copyWith(
        fontSize: 10,
        letterSpacing: 1.1,
        color: AppColors.textTertiary,
      ),
    );
  }
}

class _AdminRow extends StatelessWidget {
  const _AdminRow({
    super.key,
    required this.icon,
    required this.label,
    required this.caption,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String caption;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: 12,
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: AppColors.sky),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: AppTypography.body.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      fontVariations: const [FontVariation('wght', 600)],
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    caption,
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
      ),
    );
  }
}
