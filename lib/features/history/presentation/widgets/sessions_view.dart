import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/design/app_colors.dart';
import '../../../../app/design/app_typography.dart';
import '../../../../core/errors/app_error.dart';
import '../../../../core/utils/weight_converter.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_skeleton.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../auth/domain/weight_unit.dart';
import '../../../auth/presentation/session_controller.dart';
import '../../data/history_providers.dart';

/// Chronological session list shared by the Progreso "Sesiones" tab and the
/// legacy coach history page.
class SessionsView extends ConsumerWidget {
  const SessionsView({super.key, this.clientId, this.detailPathBuilder});

  final String? clientId;
  final String Function(String sessionId)? detailPathBuilder;

  String _tonnage(double kg, WeightUnit unit) {
    final value = unit == WeightUnit.kg ? kg : WeightConverter.kgToLb(kg);
    return '${WeightConverter.format(value)} ${unit.label}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessionsAsync = ref.watch(historyListProvider(clientId));
    final unit =
        ref.watch(sessionProvider).profile?.preferredUnit ?? WeightUnit.kg;

    return sessionsAsync.when(
      loading: () => ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        itemCount: 4,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (_, _) => const AppSkeleton(height: 76),
      ),
      error: (error, _) => ErrorView(
        message: error is AppError
            ? error.message
            : 'No se pudo cargar el historial.',
        onRetry: () => ref.invalidate(historyListProvider(clientId)),
      ),
      data: (sessions) {
        if (sessions.isEmpty) {
          return AppEmptyState(
            title: 'Todavía no hay entrenos',
            body:
                'Cuando termines una sesión aparecerá aquí con su duración '
                'y tonelaje.',
            action: AppSecondaryButton(
              label: 'Ir a Hoy',
              onPressed: () => context.go('/home'),
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          itemCount: sessions.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final session = sessions[index];
            final date = MaterialLocalizations.of(context)
                .formatMediumDate(session.startTime.toLocal());

            return AppCard(
              key: Key('history_${session.id}'),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              onTap: () => context.push(
                detailPathBuilder?.call(session.id) ?? '/history/${session.id}',
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          session.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.body.copyWith(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.text,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '$date · ${session.setCount} series · '
                          '${_tonnage(session.tonnageKg, unit)}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.caption.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${session.durationSeconds ~/ 60} min',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textSecondary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: AppColors.textTertiary,
                    semanticLabel: 'Ver detalle',
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
