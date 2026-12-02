import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/utils/weight_converter.dart';
import '../../../core/widgets/error_view.dart';
import '../../auth/domain/user_role.dart';
import '../../auth/domain/weight_unit.dart';
import '../../auth/presentation/session_controller.dart';
import '../data/history_providers.dart';
import 'widgets/sessions_view.dart';

/// Chronological history page. The personal app uses the Progreso hub; this
/// page remains for coach routes and direct links.
class HistoryPage extends ConsumerWidget {
  const HistoryPage({
    super.key,
    this.clientId,
    this.detailPathBuilder,
    this.onProgression,
    this.legacy = false,
  });

  final String? clientId;
  final String Function(String sessionId)? detailPathBuilder;
  final VoidCallback? onProgression;

  /// Coach surfaces keep the previous light Material look.
  final bool legacy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(sessionProvider).profile;

    return Scaffold(
      appBar: AppBar(
        title: Text(clientId == null ? 'Historial' : 'Historial del cliente'),
        actions: [
          if (profile?.role == UserRole.admin)
            IconButton(
              onPressed: () => context.go('/admin'),
              icon: const Icon(Icons.admin_panel_settings_outlined),
              tooltip: 'Panel Admin',
            ),
          if (clientId == null || onProgression != null)
            IconButton(
              onPressed:
                  onProgression ?? () => context.push('/history/progress'),
              icon: const Icon(Icons.show_chart),
              tooltip: 'Progresión',
            ),
        ],
      ),
      body: legacy
          ? _LegacySessionsList(
              clientId: clientId,
              detailPathBuilder: detailPathBuilder,
            )
          : SessionsView(
              clientId: clientId,
              detailPathBuilder: detailPathBuilder,
            ),
    );
  }
}

class _LegacySessionsList extends ConsumerWidget {
  const _LegacySessionsList({this.clientId, this.detailPathBuilder});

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
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => ErrorView(
        message: error is AppError
            ? error.message
            : 'No se pudo cargar el historial.',
        onRetry: () => ref.invalidate(historyListProvider(clientId)),
      ),
      data: (sessions) {
        if (sessions.isEmpty) {
          return const Center(child: Text('Todavía no hay entrenos.'));
        }

        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
          itemCount: sessions.length,
          itemBuilder: (context, index) {
            final session = sessions[index];
            final date = MaterialLocalizations.of(context)
                .formatMediumDate(session.startTime.toLocal());

            return Card(
              key: Key('history_${session.id}'),
              child: ListTile(
                title: Text(session.title),
                subtitle: Text(
                  '$date · ${session.setCount} series · '
                  '${_tonnage(session.tonnageKg, unit)}',
                ),
                trailing: Text('${session.durationSeconds ~/ 60} min'),
                onTap: () => context.push(
                  detailPathBuilder?.call(session.id) ??
                      '/history/${session.id}',
                ),
              ),
            );
          },
        );
      },
    );
  }
}
