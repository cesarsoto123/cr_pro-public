import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/design/app_colors.dart';
import '../../../app/design/app_spacing.dart';
import '../../../app/design/app_typography.dart';
import '../../../core/errors/app_error.dart';
import '../../../core/result/result.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../core/widgets/app_skeleton.dart';
import '../../../core/widgets/error_view.dart';
import '../../auth/domain/user_role.dart';
import '../data/admin_providers.dart';
import '../domain/admin_models.dart';

class AdminUsersPage extends ConsumerStatefulWidget {
  const AdminUsersPage({super.key});

  @override
  ConsumerState<AdminUsersPage> createState() => _AdminUsersPageState();
}

class _AdminUsersPageState extends ConsumerState<AdminUsersPage> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _changeRole(AdminUser user) async {
    final role = await showDialog<UserRole>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text('Rol de ${user.displayName}'),
        children: [
          for (final role in UserRole.values)
            SimpleDialogOption(
              onPressed: () => Navigator.of(context).pop(role),
              child: Text(role.label),
            ),
        ],
      ),
    );

    if (role == null) {
      return;
    }

    final result = await ref
        .read(adminRepositoryProvider)
        .setUserRole(userId: user.id, role: role);
    if (!mounted) {
      return;
    }
    _handleResult(result, 'Rol actualizado.');
  }

  Future<void> _toggleActive(AdminUser user) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(user.isActive ? 'Suspender cuenta' : 'Reactivar cuenta'),
        content: Text(
          user.isActive
              ? 'El usuario perderá el acceso a sus datos.'
              : 'El usuario recuperará el acceso.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(user.isActive ? 'Suspender' : 'Reactivar'),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      return;
    }

    final result = await ref
        .read(adminRepositoryProvider)
        .setUserActive(userId: user.id, active: !user.isActive);
    if (!mounted) {
      return;
    }
    _handleResult(
      result,
      user.isActive ? 'Cuenta suspendida.' : 'Cuenta reactivada.',
    );
  }

  Future<void> _assignCoach(AdminUser user, List<AdminUser> users) async {
    final coaches = users.where((item) => item.role == UserRole.coach).toList();
    if (coaches.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No hay usuarios con rol Coach.')),
      );
      return;
    }

    final coach = await showDialog<AdminUser>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text('Coach para ${user.displayName}'),
        children: [
          for (final coach in coaches)
            SimpleDialogOption(
              onPressed: () => Navigator.of(context).pop(coach),
              child: Text('${coach.displayName} · ${coach.email}'),
            ),
        ],
      ),
    );

    if (coach == null) {
      return;
    }

    final result = await ref
        .read(adminRepositoryProvider)
        .assignCoachClient(coachId: coach.id, clientId: user.id);
    if (!mounted) {
      return;
    }
    _handleResult(result, 'Cliente asignado al coach.');
  }

  Future<void> _removeCoach(AdminUser user, List<CoachClientLink> links) async {
    CoachClientLink? link;
    for (final item in links) {
      if (item.clientId == user.id) {
        link = item;
        break;
      }
    }
    if (link == null) {
      return;
    }

    final result = await ref
        .read(adminRepositoryProvider)
        .removeCoachClient(coachId: link.coachId, clientId: link.clientId);
    if (!mounted) {
      return;
    }
    _handleResult(result, 'Vínculo eliminado.');
  }

  void _handleResult(Result<bool> result, String successMessage) {
    switch (result) {
      case Ok<bool>():
        ref.invalidate(adminUsersProvider);
        ref.invalidate(adminLinksProvider);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(successMessage)));
      case Failure<bool>(error: final error):
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final usersAsync = ref.watch(adminUsersProvider);
    final links = ref.watch(adminLinksProvider).value ?? const [];

    return Scaffold(
      appBar: AppBar(title: const Text('Usuarios y roles')),
      body: Column(
        children: [
          const _LegacyNotice(),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
            child: TextField(
              key: const Key('admin_users_search'),
              controller: _searchController,
              style: AppTypography.body.copyWith(color: AppColors.text),
              decoration: const InputDecoration(
                hintText: 'Buscar por nombre o correo',
                prefixIcon: Icon(Icons.search, size: 20),
              ),
              onChanged: (value) => setState(() => _query = value),
            ),
          ),
          Expanded(
            child: usersAsync.when(
              loading: () => ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                itemCount: 5,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppSpacing.xs),
                itemBuilder: (_, _) => const AppSkeleton(height: 76),
              ),
              error: (error, _) => ErrorView(
                message: error is AppError
                    ? error.message
                    : 'No se pudieron cargar los usuarios.',
                onRetry: () => ref.invalidate(adminUsersProvider),
              ),
              data: (users) {
                final query = _query.trim().toLowerCase();
                final filtered = users.where((user) {
                  if (query.isEmpty) {
                    return true;
                  }
                  return user.displayName.toLowerCase().contains(query) ||
                      user.email.toLowerCase().contains(query);
                }).toList();

                if (filtered.isEmpty) {
                  return AppEmptyState(
                    icon: Icons.group_off_outlined,
                    title: 'Sin usuarios',
                    body: query.isEmpty
                        ? 'Todavía no hay cuentas registradas.'
                        : 'No hay usuarios que coincidan con la búsqueda.',
                    action: SizedBox.shrink(),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.xs),
                  itemBuilder: (context, index) {
                    final user = filtered[index];
                    final hasLink = links.any(
                      (link) => link.clientId == user.id,
                    );
                    final initial = user.displayName.trim().isEmpty
                        ? '?'
                        : String.fromCharCode(
                            user.displayName.trim().runes.first,
                          ).toUpperCase();

                    return AppCard(
                      key: Key('admin_user_${user.id}'),
                      padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: user.isActive
                                  ? AppColors.sky.withValues(alpha: 0.12)
                                  : AppColors.disabled,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              initial,
                              style: AppTypography.title.copyWith(
                                fontSize: 15,
                                color: user.isActive
                                    ? AppColors.sky
                                    : AppColors.textTertiary,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  user.displayName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.body.copyWith(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    fontVariations: const [
                                      FontVariation('wght', 600),
                                    ],
                                    color: AppColors.text,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${user.email} · ${user.role.label}'
                                  '${user.isActive ? '' : ' · Suspendido'}',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.caption.copyWith(
                                    color: user.isActive
                                        ? AppColors.textSecondary
                                        : AppColors.warning,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          PopupMenuButton<String>(
                            icon: const Icon(
                              Icons.more_horiz_rounded,
                              color: AppColors.textTertiary,
                            ),
                            onSelected: (value) {
                              switch (value) {
                                case 'role':
                                  _changeRole(user);
                                case 'active':
                                  _toggleActive(user);
                                case 'assign':
                                  _assignCoach(user, users);
                                case 'remove':
                                  _removeCoach(user, links);
                              }
                            },
                            itemBuilder: (context) => [
                              const PopupMenuItem(
                                value: 'role',
                                child: Text('Cambiar rol'),
                              ),
                              PopupMenuItem(
                                value: 'active',
                                child: Text(
                                  user.isActive ? 'Suspender' : 'Reactivar',
                                ),
                              ),
                              if (user.role == UserRole.client)
                                const PopupMenuItem(
                                  value: 'assign',
                                  child: Text('Asignar coach'),
                                ),
                              if (user.role == UserRole.client && hasLink)
                                const PopupMenuItem(
                                  value: 'remove',
                                  child: Text('Quitar coach'),
                                ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _LegacyNotice extends StatelessWidget {
  const _LegacyNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadii.control),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.24)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 16,
            color: AppColors.warning,
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              'Herramienta heredada · fuera del flujo personal.',
              style: AppTypography.caption.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
