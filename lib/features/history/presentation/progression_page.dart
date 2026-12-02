import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/utils/weight_converter.dart';
import '../../../core/widgets/error_view.dart';
import '../../auth/domain/weight_unit.dart';
import '../../auth/presentation/session_controller.dart';
import '../../exercises/presentation/catalog_controller.dart';
import '../data/history_providers.dart';

class ProgressionPage extends ConsumerStatefulWidget {
  const ProgressionPage({super.key, this.clientId, this.title});

  final String? clientId;
  final String? title;

  @override
  ConsumerState<ProgressionPage> createState() => _ProgressionPageState();
}

class _ProgressionPageState extends ConsumerState<ProgressionPage> {
  String? _exerciseId;

  String _weight(double kg, WeightUnit unit) {
    final value = unit == WeightUnit.kg ? kg : WeightConverter.kgToLb(kg);
    return '${WeightConverter.format(value)} ${unit.label}';
  }

  @override
  Widget build(BuildContext context) {
    final catalogAsync = ref.watch(catalogProvider);
    final unit =
        ref.watch(sessionProvider).profile?.preferredUnit ?? WeightUnit.kg;
    final exercises = catalogAsync.value?.exercises ?? const [];
    final selectedId =
        _exerciseId ?? (exercises.isEmpty ? null : exercises.first.id);

    return Scaffold(
      appBar: AppBar(title: Text(widget.title ?? 'Progresión')),
      body: catalogAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ErrorView(
          message: error is AppError
              ? error.message
              : 'No se pudo cargar el catálogo.',
          onRetry: () => ref.invalidate(catalogProvider),
        ),
        data: (_) {
          if (selectedId == null) {
            return const Center(child: Text('No hay ejercicios.'));
          }

          final progressAsync = ref.watch(
            progressProvider((
              exerciseId: selectedId,
              clientId: widget.clientId,
            )),
          );

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: DropdownButtonFormField<String>(
                  initialValue: selectedId,
                  decoration: const InputDecoration(
                    labelText: 'Ejercicio',
                    prefixIcon: Icon(Icons.fitness_center),
                  ),
                  items: [
                    for (final exercise in exercises)
                      DropdownMenuItem(
                        value: exercise.id,
                        child: Text(exercise.name),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _exerciseId = value);
                    }
                  },
                ),
              ),
              Expanded(
                child: progressAsync.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (error, _) => ErrorView(
                    message: error is AppError
                        ? error.message
                        : 'No se pudo cargar la progresión.',
                    onRetry: () => ref.invalidate(
                      progressProvider((
                        exerciseId: selectedId,
                        clientId: widget.clientId,
                      )),
                    ),
                  ),
                  data: (points) {
                    if (points.isEmpty) {
                      return const Center(
                        child: Text(
                          'Aún no hay registros para este ejercicio.',
                        ),
                      );
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                      itemCount: points.length,
                      itemBuilder: (context, index) {
                        final point = points[index];
                        return Card(
                          child: ListTile(
                            title: Text(
                              MaterialLocalizations.of(context)
                                  .formatMediumDate(point.date.toLocal()),
                            ),
                            subtitle: Text(
                              'Mejor peso: ${_weight(point.maxWeightKg, unit)}',
                            ),
                            trailing: Text(
                              'Volumen: ${_weight(point.volumeKg, unit)}',
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
