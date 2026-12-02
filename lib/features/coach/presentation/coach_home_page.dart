import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/session_actions.dart';
import '../../../core/errors/app_error.dart';
import '../../../core/widgets/app_logo.dart';
import '../../../core/widgets/error_view.dart';
import '../data/coach_providers.dart';

class CoachHomePage extends ConsumerWidget {
  const CoachHomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clientsAsync = ref.watch(coachClientsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const AppLogoTitle('CRpro Coach'),
        actions: const [SessionActions(showProfile: false)],
      ),
      body: clientsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ErrorView(
          message: error is AppError
              ? error.message
              : 'No se pudieron cargar los clientes.',
          onRetry: () => ref.invalidate(coachClientsProvider),
        ),
        data: (clients) {
          if (clients.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No tienes clientes asignados. Un administrador debe '
                  'vincularlos.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
            itemCount: clients.length,
            itemBuilder: (context, index) {
              final client = clients[index];
              final last = client.lastWorkoutAt == null
                  ? 'Sin entrenamientos'
                  : 'Último: ${MaterialLocalizations.of(context).formatMediumDate(client.lastWorkoutAt!.toLocal())}';

              return Card(
                key: Key('coach_client_${client.clientId}'),
                child: ListTile(
                  leading: const Icon(Icons.person_outline),
                  title: Text(client.displayName),
                  subtitle: Text('${client.email}\n$last'),
                  isThreeLine: true,
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () =>
                      context.push('/coach/clients/${client.clientId}'),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
