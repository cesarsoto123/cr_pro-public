import 'dart:async';

import 'package:cr_pro/app/theme.dart';
import 'package:cr_pro/core/errors/app_error.dart';
import 'package:cr_pro/core/result/result.dart';
import 'package:cr_pro/core/widgets/app_button.dart';
import 'package:cr_pro/core/widgets/app_delta_chip.dart';
import 'package:cr_pro/features/auth/domain/weight_unit.dart';
import 'package:cr_pro/features/workout/data/exercise_bests_providers.dart';
import 'package:cr_pro/features/workout/data/workout_providers.dart';
import 'package:cr_pro/features/workout/domain/exercise_best.dart';
import 'package:cr_pro/features/workout/domain/exercise_bests_repository.dart';
import 'package:cr_pro/features/workout/domain/finish_models.dart';
import 'package:cr_pro/features/workout/domain/workout_models.dart';
import 'package:cr_pro/features/workout/domain/workout_repository.dart';
import 'package:cr_pro/features/workout/presentation/widgets/finish_summary_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

typedef _SaveHandler = Future<Result<FinishResult>> Function(
  FinishChoice choice,
  String? title,
);

void main() {
  group('FinishSummarySheet', () {
    testWidgets('plantilla sin cambios: actualizar solo valores por defecto', (
      tester,
    ) async {
      final calls = <({FinishChoice choice, String? title})>[];

      await _pumpHost(
        tester,
        session: _session(),
        onSave: (choice, title) async {
          calls.add((choice: choice, title: title));
          return const Ok(FinishResult(sessionId: 'saved'));
        },
      );
      await _openSheet(tester);

      expect(find.text('Tu sesión'), findsOneWidget);
      expect(find.text('Actualizar la plantilla completa'), findsOneWidget);
      expect(find.text('Actualizar solo los valores'), findsOneWidget);
      expect(find.text('Guardar como plantilla nueva'), findsNothing);
      expect(find.text('Guardar solo el entrenamiento'), findsNothing);
      expect(
        find.byKey(const Key('finish_template_equal_helper')),
        findsOneWidget,
      );
      expect(
        find.text(
          'Ambas opciones dejan la plantilla igual. Recomendamos actualizar '
          'solo los valores.',
        ),
        findsOneWidget,
      );
      expect(
        find.text('El entrenamiento se guarda siempre en tu historial.'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('finish_save')));
      await tester.pumpAndSettle();

      expect(calls, hasLength(1));
      expect(calls.single.choice, FinishChoice.updateTemplateValues);
      expect(calls.single.title, isNull);
    });

    testWidgets('la ayuda de igualdad se oculta si falta una serie', (
      tester,
    ) async {
      await _pumpHost(
        tester,
        session: _session(
          exercises: [
            _exercise(
              sets: const [
                ActiveSet(setNumber: 1, weightKg: 45, reps: 8, completed: true),
                ActiveSet(setNumber: 2, weightKg: 45, reps: 8),
              ],
            ),
          ],
        ),
      );
      await _openSheet(tester);

      expect(
        find.byKey(const Key('finish_template_equal_helper')),
        findsNothing,
      );
      expect(find.text('Actualizar solo los valores'), findsOneWidget);
    });

    testWidgets('con cambios estructurales: plantilla completa por defecto', (
      tester,
    ) async {
      final calls = <FinishChoice>[];

      await _pumpHost(
        tester,
        session: _session(),
        hasStructuralChanges: true,
        onSave: (choice, title) async {
          calls.add(choice);
          return const Ok(FinishResult(sessionId: 'saved'));
        },
      );
      await _openSheet(tester);

      expect(
        find.byKey(const Key('finish_template_equal_helper')),
        findsNothing,
      );

      await tester.tap(find.byKey(const Key('finish_save')));
      await tester.pumpAndSettle();

      expect(calls.single, FinishChoice.updateTemplateFull);
    });

    testWidgets('cambiar la opción de plantilla guarda la elección', (
      tester,
    ) async {
      final calls = <FinishChoice>[];

      await _pumpHost(
        tester,
        session: _session(),
        onSave: (choice, title) async {
          calls.add(choice);
          return const Ok(FinishResult(sessionId: 'saved'));
        },
      );
      await _openSheet(tester);

      await _tapVisible(tester, find.byKey(const Key('finish_option_full')));
      await tester.tap(find.byKey(const Key('finish_save')));
      await tester.pumpAndSettle();

      expect(calls.single, FinishChoice.updateTemplateFull);
    });

    testWidgets('sesión libre: plantilla nueva o solo el historial', (
      tester,
    ) async {
      final calls = <({FinishChoice choice, String? title})>[];

      await _pumpHost(
        tester,
        session: _session(routineId: null, title: 'Pierna libre'),
        onSave: (choice, title) async {
          calls.add((choice: choice, title: title));
          return const Ok(FinishResult(sessionId: 'saved'));
        },
      );
      await _openSheet(tester);

      expect(find.text('Guardar como plantilla nueva'), findsOneWidget);
      expect(find.text('Guardar solo el entrenamiento'), findsOneWidget);
      expect(find.text('Actualizar la plantilla completa'), findsNothing);
      expect(find.text('Actualizar solo los valores'), findsNothing);
      expect(find.byKey(const Key('finish_template_title')), findsNothing);

      await tester.tap(find.byKey(const Key('finish_save')));
      await tester.pumpAndSettle();

      expect(calls.single.choice, FinishChoice.saveValues);
      expect(calls.single.title, isNull);
    });

    testWidgets('guardar como plantilla nueva pide título y lo envía', (
      tester,
    ) async {
      final calls = <({FinishChoice choice, String? title})>[];

      await _pumpHost(
        tester,
        session: _session(routineId: null, title: 'Pierna libre'),
        onSave: (choice, title) async {
          calls.add((choice: choice, title: title));
          return const Ok(FinishResult(sessionId: 'saved', templateId: 't1'));
        },
      );
      await _openSheet(tester);

      await _tapVisible(
        tester,
        find.byKey(const Key('finish_option_new_template')),
      );

      final titleField = find.byKey(const Key('finish_template_title'));
      expect(titleField, findsOneWidget);
      final field = tester.widget<TextField>(titleField);
      expect(field.controller!.text, 'Pierna libre');

      await tester.enterText(titleField, 'Pierna nueva');
      await tester.tap(find.byKey(const Key('finish_save')));
      await tester.pumpAndSettle();

      expect(calls.single.choice, FinishChoice.saveAsTemplate);
      expect(calls.single.title, 'Pierna nueva');
    });

    testWidgets('título en blanco usa el título de la sesión', (tester) async {
      final calls = <({FinishChoice choice, String? title})>[];

      await _pumpHost(
        tester,
        session: _session(routineId: null, title: 'Pierna libre'),
        onSave: (choice, title) async {
          calls.add((choice: choice, title: title));
          return const Ok(FinishResult(sessionId: 'saved'));
        },
      );
      await _openSheet(tester);

      await _tapVisible(
        tester,
        find.byKey(const Key('finish_option_new_template')),
      );

      final titleField = find.byKey(const Key('finish_template_title'));
      await tester.ensureVisible(titleField);
      await tester.enterText(titleField, '   ');
      await tester.tap(find.byKey(const Key('finish_save')));
      await tester.pumpAndSettle();

      expect(calls.single.choice, FinishChoice.saveAsTemplate);
      expect(calls.single.title, 'Pierna libre');
    });

    testWidgets('descartar cierra el resumen sin guardar', (tester) async {
      var saves = 0;
      var resultReceived = false;
      FinishResult? popped;

      await _pumpHost(
        tester,
        session: _session(),
        onResult: (result) {
          resultReceived = true;
          popped = result;
        },
        onSave: (choice, title) async {
          saves++;
          return const Ok(FinishResult(sessionId: 'saved'));
        },
      );
      await _openSheet(tester);

      await tester.tap(find.byKey(const Key('finish_discard')));
      await tester.pumpAndSettle();

      expect(find.byType(FinishSummarySheet), findsNothing);
      expect(resultReceived, isTrue);
      expect(popped, isNull);
      expect(saves, 0);
    });

    testWidgets('éxito: hace pop con FinishResult', (tester) async {
      FinishResult? popped;

      await _pumpHost(
        tester,
        session: _session(),
        onResult: (result) => popped = result,
        onSave: (choice, title) async =>
            const Ok(FinishResult(sessionId: 'session-9', templateId: 't-9')),
      );
      await _openSheet(tester);

      await tester.tap(find.byKey(const Key('finish_save')));
      await tester.pumpAndSettle();

      expect(find.byType(FinishSummarySheet), findsNothing);
      expect(popped?.sessionId, 'session-9');
      expect(popped?.templateId, 't-9');
    });

    testWidgets('error al guardar: sigue abierto, muestra error y reintenta', (
      tester,
    ) async {
      var attempts = 0;
      FinishResult? popped;

      await _pumpHost(
        tester,
        session: _session(),
        onResult: (result) => popped = result,
        onSave: (choice, title) async {
          attempts++;
          if (attempts == 1) {
            return const Failure(NetworkError('Sin conexión'));
          }
          return const Ok(FinishResult(sessionId: 'saved'));
        },
      );
      await _openSheet(tester);

      await tester.tap(find.byKey(const Key('finish_save')));
      await tester.pumpAndSettle();

      expect(find.byType(FinishSummarySheet), findsOneWidget);
      expect(find.text('Sin conexión'), findsOneWidget);
      expect(popped, isNull);
      final button = tester.widget<AppPrimaryButton>(
        find.byKey(const Key('finish_save')),
      );
      expect(button.onPressed, isNotNull);

      await tester.tap(find.byKey(const Key('finish_save')));
      await tester.pumpAndSettle();

      expect(attempts, 2);
      expect(popped?.sessionId, 'saved');
    });

    testWidgets('reabrir el resumen refresca las mejores marcas', (
      tester,
    ) async {
      final bestsRepository = _FakeExerciseBestsRepository(
        bests: const [
          ExerciseBest(
            exerciseId: 'e1',
            maxWeightKg: 50,
            repsAtMaxWeight: 8,
            maxReps: 8,
            weightAtMaxReps: 50,
          ),
        ],
      );

      await _pumpHost(
        tester,
        session: _session(
          exercises: [
            _exercise(
              sets: const [
                ActiveSet(setNumber: 1, weightKg: 45, reps: 8, completed: true),
              ],
            ),
          ],
        ),
        bestsRepository: bestsRepository,
      );

      await _openSheet(tester);
      expect(find.text('RÉCORD'), findsNothing);

      await tester.tap(find.byKey(const Key('finish_discard')));
      await tester.pumpAndSettle();
      expect(find.byType(FinishSummarySheet), findsNothing);

      bestsRepository.bests = const [
        ExerciseBest(
          exerciseId: 'e1',
          maxWeightKg: 40,
          repsAtMaxWeight: 8,
          maxReps: 8,
          weightAtMaxReps: 40,
        ),
      ];

      await _openSheet(tester);

      expect(bestsRepository.calls, 2);
      expect(find.text('RÉCORD'), findsOneWidget);
    });

    testWidgets('reabrir tras un fallo de bests vuelve a consultarlos', (
      tester,
    ) async {
      final bestsRepository = _FakeExerciseBestsRepository(
        failure: const NetworkError(),
      );

      await _pumpHost(
        tester,
        session: _session(
          exercises: [
            _exercise(
              sets: const [
                ActiveSet(setNumber: 1, weightKg: 45, reps: 8, completed: true),
              ],
            ),
          ],
        ),
        bestsRepository: bestsRepository,
      );

      await _openSheet(tester);
      expect(find.text('Los récords se confirman al guardar'), findsOneWidget);

      await tester.tap(find.byKey(const Key('finish_discard')));
      await tester.pumpAndSettle();

      bestsRepository.failure = null;
      bestsRepository.bests = const [
        ExerciseBest(
          exerciseId: 'e1',
          maxWeightKg: 40,
          repsAtMaxWeight: 8,
          maxReps: 8,
          weightAtMaxReps: 40,
        ),
      ];

      await _openSheet(tester);

      expect(bestsRepository.calls, 2);
      expect(find.text('Los récords se confirman al guardar'), findsNothing);
      expect(find.text('RÉCORD'), findsOneWidget);
    });

    testWidgets('no permite doble submit mientras guarda', (tester) async {
      final completer = Completer<Result<FinishResult>>();
      var calls = 0;

      await _pumpHost(
        tester,
        session: _session(),
        onSave: (choice, title) {
          calls++;
          return completer.future;
        },
      );
      await _openSheet(tester);

      await tester.tap(find.byKey(const Key('finish_save')));
      await tester.pump();

      expect(calls, 1);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await tester.tap(find.byKey(const Key('finish_save')));
      await tester.pump();

      expect(calls, 1);

      completer.complete(const Ok(FinishResult(sessionId: 'saved')));
      await tester.pumpAndSettle();

      expect(find.byType(FinishSummarySheet), findsNothing);
    });

    testWidgets('muestra un récord de una serie nueva fuera de la mejora', (
      tester,
    ) async {
      await _pumpHost(
        tester,
        session: _session(
          exercises: [
            _exercise(
              sets: const [
                ActiveSet(setNumber: 1, weightKg: 45, reps: 8, completed: true),
                ActiveSet(setNumber: 2, weightKg: 50, reps: 5, completed: true),
              ],
            ),
          ],
        ),
        ghosts: {
          'e1': const [GhostSet(setNumber: 1, weightKg: 40, reps: 8)],
        },
        bests: const [
          ExerciseBest(
            exerciseId: 'e1',
            maxWeightKg: 45,
            repsAtMaxWeight: 8,
            maxReps: 10,
            weightAtMaxReps: 40,
          ),
        ],
      );
      await _openSheet(tester);

      expect(find.text('+5 kg'), findsOneWidget);
      expect(find.text('Récords de hoy'), findsOneWidget);
      expect(find.text('RÉCORD'), findsOneWidget);
      expect(find.text('Serie 2 · 50 kg × 5'), findsOneWidget);
    });

    testWidgets('marca RÉCORD en la mejora cuando también es récord', (
      tester,
    ) async {
      await _pumpHost(
        tester,
        session: _session(
          exercises: [
            _exercise(
              sets: const [
                ActiveSet(setNumber: 1, weightKg: 45, reps: 8, completed: true),
              ],
            ),
          ],
        ),
        ghosts: {
          'e1': const [GhostSet(setNumber: 1, weightKg: 40, reps: 8)],
        },
        bests: const [
          ExerciseBest(
            exerciseId: 'e1',
            maxWeightKg: 40,
            repsAtMaxWeight: 8,
            maxReps: 8,
            weightAtMaxReps: 40,
          ),
        ],
      );
      await _openSheet(tester);

      expect(find.text('RÉCORD'), findsOneWidget);
      expect(find.text('Récords de hoy'), findsNothing);
    });

    testWidgets('las mejoras nunca usan chips atenuados', (tester) async {
      await _pumpHost(
        tester,
        session: _session(
          exercises: [
            _exercise(
              sets: const [
                ActiveSet(setNumber: 1, weightKg: 45, reps: 6, completed: true),
              ],
            ),
            _exercise(
              exerciseId: 'e2',
              name: 'Sentadilla',
              sets: const [
                ActiveSet(
                  setNumber: 1,
                  weightKg: 40,
                  reps: 10,
                  completed: true,
                ),
              ],
            ),
          ],
        ),
        ghosts: {
          'e1': const [GhostSet(setNumber: 1, weightKg: 40, reps: 8)],
          'e2': const [GhostSet(setNumber: 1, weightKg: 40, reps: 8)],
        },
      );
      await _openSheet(tester);

      final chips = tester.widgetList<DeltaChip>(find.byType(DeltaChip));
      expect(chips, hasLength(2));
      expect(chips.map((chip) => chip.kind), contains(DeltaKind.weight));
      expect(chips.map((chip) => chip.kind), contains(DeltaKind.reps));
      expect(chips.any((chip) => chip.kind == DeltaKind.muted), isFalse);
      expect(find.text('-2 reps'), findsNothing);
    });

    testWidgets(
      'solo fallan los bests: mejoras visibles y nota de confirmación',
      (tester) async {
        await _pumpHost(
          tester,
          session: _session(
            exercises: [
              _exercise(
                sets: const [
                  ActiveSet(
                    setNumber: 1,
                    weightKg: 45,
                    reps: 8,
                    completed: true,
                  ),
                ],
              ),
            ],
          ),
          ghosts: {
            'e1': const [GhostSet(setNumber: 1, weightKg: 40, reps: 8)],
          },
          bestsFailure: const NetworkError(),
        );
        await _openSheet(tester);

        expect(find.text('+5 kg'), findsOneWidget);
        expect(
          find.text('Los récords se confirman al guardar'),
          findsOneWidget,
        );
        expect(find.text('RÉCORD'), findsNothing);
      },
    );

    testWidgets(
      'solo fallan los fantasmas: estado honesto sin nota de récords',
      (tester) async {
        await _pumpHost(
          tester,
          session: _session(
            exercises: [
              _exercise(
                sets: const [
                  ActiveSet(
                    setNumber: 1,
                    weightKg: 45,
                    reps: 8,
                    completed: true,
                  ),
                ],
              ),
            ],
          ),
          ghostFailures: const {'e1': NetworkError()},
        );
        await _openSheet(tester);

        expect(
          find.text(
            'No pudimos cargar las comparaciones de la sesión anterior.',
          ),
          findsOneWidget,
        );
        expect(
          find.text('Sin mejoras hoy. La sesión cuenta igual.'),
          findsNothing,
        );
        expect(find.text('Los récords se confirman al guardar'), findsNothing);
        expect(
          find.byKey(const Key('finish_comparisons_unavailable')),
          findsOneWidget,
        );
      },
    );

    testWidgets('fallan fantasmas y bests: muestra ambos avisos honestos', (
      tester,
    ) async {
      await _pumpHost(
        tester,
        session: _session(
          exercises: [
            _exercise(
              sets: const [
                ActiveSet(setNumber: 1, weightKg: 45, reps: 8, completed: true),
              ],
            ),
          ],
        ),
        ghostFailures: const {'e1': NetworkError()},
        bestsFailure: const NetworkError(),
      );
      await _openSheet(tester);

      expect(
        find.text('No pudimos cargar las comparaciones de la sesión anterior.'),
        findsOneWidget,
      );
      expect(find.text('Los récords se confirman al guardar'), findsOneWidget);
      expect(
        find.text('Sin mejoras hoy. La sesión cuenta igual.'),
        findsNothing,
      );
    });

    testWidgets('fallo parcial de fantasmas avisa que faltan comparaciones', (
      tester,
    ) async {
      await _pumpHost(
        tester,
        session: _session(
          exercises: [
            _exercise(
              sets: const [
                ActiveSet(setNumber: 1, weightKg: 45, reps: 8, completed: true),
              ],
            ),
            _exercise(
              exerciseId: 'e2',
              name: 'Sentadilla',
              sets: const [
                ActiveSet(
                  setNumber: 1,
                  weightKg: 40,
                  reps: 10,
                  completed: true,
                ),
              ],
            ),
          ],
        ),
        ghosts: {
          'e2': const [GhostSet(setNumber: 1, weightKg: 40, reps: 8)],
        },
        ghostFailures: const {'e1': NetworkError()},
      );
      await _openSheet(tester);

      expect(find.text('+2 reps'), findsOneWidget);
      expect(
        find.text(
          'No pudimos cargar todas las comparaciones de la sesión anterior.',
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('finish_partial_comparisons_note')),
        findsOneWidget,
      );
      expect(
        find.text('Sin mejoras hoy. La sesión cuenta igual.'),
        findsNothing,
      );
    });

    testWidgets('muestra carga separada mientras llegan fantasmas y bests', (
      tester,
    ) async {
      await _pumpHost(
        tester,
        session: _session(
          exercises: [
            _exercise(
              sets: const [
                ActiveSet(setNumber: 1, weightKg: 45, reps: 8, completed: true),
              ],
            ),
          ],
        ),
        ghosts: {
          'e1': const [GhostSet(setNumber: 1, weightKg: 40, reps: 8)],
        },
        bests: const [
          ExerciseBest(
            exerciseId: 'e1',
            maxWeightKg: 40,
            repsAtMaxWeight: 8,
            maxReps: 8,
            weightAtMaxReps: 40,
          ),
        ],
        ghostDelay: const Duration(seconds: 1),
        bestsDelay: const Duration(seconds: 1),
      );

      await tester.tap(find.byKey(const Key('open_sheet')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Calculando mejoras…'), findsOneWidget);
      expect(find.text('Calculando récords…'), findsOneWidget);
      expect(
        find.byKey(const Key('finish_improvements_loading')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('finish_records_loading')), findsOneWidget);

      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      expect(find.text('Calculando mejoras…'), findsNothing);
      expect(find.text('Calculando récords…'), findsNothing);
      expect(find.text('+5 kg'), findsOneWidget);
      expect(find.text('RÉCORD'), findsOneWidget);
    });

    testWidgets('las mejoras aparecen aunque los bests sigan cargando', (
      tester,
    ) async {
      await _pumpHost(
        tester,
        session: _session(
          exercises: [
            _exercise(
              sets: const [
                ActiveSet(setNumber: 1, weightKg: 45, reps: 8, completed: true),
              ],
            ),
          ],
        ),
        ghosts: {
          'e1': const [GhostSet(setNumber: 1, weightKg: 40, reps: 8)],
        },
        bests: const [
          ExerciseBest(
            exerciseId: 'e1',
            maxWeightKg: 40,
            repsAtMaxWeight: 8,
            maxReps: 8,
            weightAtMaxReps: 40,
          ),
        ],
        bestsDelay: const Duration(seconds: 1),
      );

      await tester.tap(find.byKey(const Key('open_sheet')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('+5 kg'), findsOneWidget);
      expect(
        find.byKey(const Key('finish_improvements_loading')),
        findsNothing,
      );
      expect(find.byKey(const Key('finish_records_loading')), findsOneWidget);
      expect(find.text('RÉCORD'), findsNothing);

      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('finish_records_loading')), findsNothing);
      expect(find.text('RÉCORD'), findsOneWidget);
    });

    testWidgets('los récords aparecen aunque falten los fantasmas', (
      tester,
    ) async {
      await _pumpHost(
        tester,
        session: _session(
          exercises: [
            _exercise(
              sets: const [
                ActiveSet(setNumber: 1, weightKg: 45, reps: 8, completed: true),
              ],
            ),
          ],
        ),
        ghosts: {
          'e1': const [GhostSet(setNumber: 1, weightKg: 40, reps: 8)],
        },
        bests: const [
          ExerciseBest(
            exerciseId: 'e1',
            maxWeightKg: 40,
            repsAtMaxWeight: 8,
            maxReps: 8,
            weightAtMaxReps: 40,
          ),
        ],
        ghostDelay: const Duration(seconds: 1),
      );

      await tester.tap(find.byKey(const Key('open_sheet')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(
        find.byKey(const Key('finish_improvements_loading')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('finish_records_loading')), findsNothing);
      expect(find.text('Récords de hoy'), findsOneWidget);
      expect(find.text('RÉCORD'), findsOneWidget);
      expect(find.text('Serie 1 · 45 kg × 8'), findsOneWidget);

      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('finish_improvements_loading')),
        findsNothing,
      );
      expect(find.text('+5 kg'), findsOneWidget);
      expect(find.text('RÉCORD'), findsOneWidget);
      expect(find.text('Récords de hoy'), findsNothing);
    });

    testWidgets('plantilla no disponible guarda solo el historial', (
      tester,
    ) async {
      final calls = <FinishChoice>[];

      await _pumpHost(
        tester,
        session: _session(),
        templateUnavailable: true,
        templateWarning:
            'No pudimos cargar la plantilla. Puedes guardar el entrenamiento '
            'solo en tu historial.',
        onSave: (choice, title) async {
          calls.add(choice);
          return const Ok(FinishResult(sessionId: 'saved'));
        },
      );
      await _openSheet(tester);

      expect(find.byKey(const Key('finish_template_warning')), findsOneWidget);
      expect(find.text('Plantilla no disponible'), findsOneWidget);
      expect(find.text('Guardar solo el entrenamiento'), findsOneWidget);
      expect(find.text('Actualizar solo los valores'), findsNothing);
      expect(find.text('Actualizar la plantilla completa'), findsNothing);
      expect(
        find.byKey(const Key('finish_template_equal_helper')),
        findsNothing,
      );

      await tester.tap(find.byKey(const Key('finish_save')));
      await tester.pumpAndSettle();

      expect(calls.single, FinishChoice.saveValues);
    });

    testWidgets('el primer récord dispara un háptico medio una sola vez', (
      tester,
    ) async {
      final haptics = _recordHaptics(tester);

      await _pumpHost(
        tester,
        session: _session(
          exercises: [
            _exercise(
              sets: const [
                ActiveSet(setNumber: 1, weightKg: 45, reps: 8, completed: true),
              ],
            ),
          ],
        ),
        ghosts: {
          'e1': const [GhostSet(setNumber: 1, weightKg: 40, reps: 8)],
        },
        bests: const [
          ExerciseBest(
            exerciseId: 'e1',
            maxWeightKg: 40,
            repsAtMaxWeight: 8,
            maxReps: 8,
            weightAtMaxReps: 40,
          ),
        ],
        disableAnimations: true,
      );
      await _openSheet(tester);

      expect(find.text('RÉCORD'), findsOneWidget);
      expect(find.text('+5 kg'), findsOneWidget);
      expect(find.byKey(const Key('finish_record_band_e1_1')), findsOneWidget);
      expect(tester.takeException(), isNull);
      expect(haptics, ['HapticFeedbackType.mediumImpact']);

      await _tapVisible(tester, find.byKey(const Key('finish_option_full')));
      await tester.pump();

      expect(haptics, hasLength(1));
    });

    testWidgets('las opciones exponen selección y habilitación', (
      tester,
    ) async {
      await _pumpHost(tester, session: _session());
      await _openSheet(tester);

      Semantics choice(String key) {
        return tester.widget<Semantics>(
          find
              .descendant(
                of: find.byKey(Key(key)),
                matching: find.byType(Semantics),
              )
              .first,
        );
      }

      final values = choice('finish_option_values');
      expect(values.properties.selected, isTrue);
      expect(values.properties.enabled, isTrue);
      expect(values.properties.button, isTrue);

      final full = choice('finish_option_full');
      expect(full.properties.selected, isFalse);
      expect(full.properties.enabled, isTrue);
    });

    testWidgets('cabe a 360 px con texto 1.3x sin desbordarse', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await _pumpHost(
        tester,
        session: _session(
          title: 'Empuje pesado de pecho y tríceps',
          exercises: [
            _exercise(
              name: 'Press de banca con barra',
              sets: const [
                ActiveSet(
                  setNumber: 1,
                  weightKg: 100,
                  reps: 12,
                  completed: true,
                ),
                ActiveSet(
                  setNumber: 2,
                  weightKg: 100,
                  reps: 10,
                  completed: true,
                ),
              ],
            ),
          ],
        ),
        ghosts: {
          'e1': const [GhostSet(setNumber: 1, weightKg: 95, reps: 8)],
        },
        bestsFailure: const NetworkError(),
      );
      await _openSheet(tester);

      expect(tester.takeException(), isNull);
      expect(find.text('Tu sesión'), findsOneWidget);
      expect(
        find.byKey(const Key('finish_save')).hitTestable(),
        findsOneWidget,
      );

      await tester.ensureVisible(find.byKey(const Key('finish_option_values')));
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.text('Actualizar solo los valores'), findsOneWidget);
    });
  });
}

Future<void> _pumpHost(
  WidgetTester tester, {
  required ActiveSession session,
  _SaveHandler? onSave,
  WeightUnit unit = WeightUnit.kg,
  bool hasStructuralChanges = false,
  String? templateWarning,
  bool templateUnavailable = false,
  bool disableAnimations = false,
  Map<String, List<GhostSet>> ghosts = const {},
  Map<String, AppError> ghostFailures = const {},
  List<ExerciseBest> bests = const [],
  _FakeExerciseBestsRepository? bestsRepository,
  AppError? bestsFailure,
  Duration ghostDelay = Duration.zero,
  Duration bestsDelay = Duration.zero,
  ValueChanged<FinishResult?>? onResult,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        ghostRepositoryProvider.overrideWithValue(
          _FakeGhostRepository(
            ghosts: ghosts,
            failures: ghostFailures,
            delay: ghostDelay,
          ),
        ),
        exerciseBestsRepositoryProvider.overrideWithValue(
          bestsRepository ??
              _FakeExerciseBestsRepository(
                bests: bests,
                failure: bestsFailure,
                delay: bestsDelay,
              ),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.dark,
        builder: disableAnimations
            ? (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(disableAnimations: true),
                child: child!,
              )
            : null,
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: TextButton(
                key: const Key('open_sheet'),
                onPressed: () async {
                  final result = await showModalBottomSheet<FinishResult>(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (_) => FractionallySizedBox(
                      heightFactor: 0.94,
                      child: FinishSummarySheet(
                        session: session,
                        unit: unit,
                        hasStructuralChanges: hasStructuralChanges,
                        templateWarning: templateWarning,
                        templateUnavailable: templateUnavailable,
                        onSave:
                            onSave ??
                            (choice, title) async =>
                                const Ok(FinishResult(sessionId: 'saved')),
                      ),
                    ),
                  );
                  onResult?.call(result);
                },
                child: const Text('Abrir resumen'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

Future<void> _openSheet(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('open_sheet')));
  await tester.pumpAndSettle();
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await tester.pump();
}

ActiveSession _session({
  String? routineId = 'template-1',
  String title = 'Empuje',
  List<ActiveExercise>? exercises,
}) {
  return ActiveSession(
    clientSessionId: 'session-1',
    title: title,
    routineId: routineId,
    startedAtMs: DateTime.now()
        .subtract(const Duration(minutes: 45))
        .millisecondsSinceEpoch,
    exercises:
        exercises ??
        [
          _exercise(
            sets: const [
              ActiveSet(setNumber: 1, weightKg: 45, reps: 8, completed: true),
            ],
          ),
        ],
  );
}

ActiveExercise _exercise({
  String exerciseId = 'e1',
  String name = 'Press de banca',
  required List<ActiveSet> sets,
}) {
  return ActiveExercise(
    exerciseId: exerciseId,
    name: name,
    sortOrder: 1,
    sets: sets,
  );
}

class _FakeGhostRepository implements GhostRepository {
  _FakeGhostRepository({
    this.ghosts = const {},
    this.failures = const {},
    this.delay = Duration.zero,
  });

  final Map<String, List<GhostSet>> ghosts;
  final Map<String, AppError> failures;
  final Duration delay;

  @override
  Future<Result<List<GhostSet>>> fetchLastLogs(String exerciseId) async {
    if (delay > Duration.zero) {
      await Future<void>.delayed(delay);
    }
    final failure = failures[exerciseId];
    if (failure != null) {
      return Failure(failure);
    }
    return Ok(ghosts[exerciseId] ?? const []);
  }
}

List<String> _recordHaptics(WidgetTester tester) {
  final calls = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      if (call.method == 'HapticFeedback.vibrate') {
        calls.add(call.arguments as String);
      }
      return null;
    },
  );
  addTearDown(() {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    );
  });
  return calls;
}

class _FakeExerciseBestsRepository implements ExerciseBestsRepository {
  _FakeExerciseBestsRepository({
    this.bests = const [],
    this.failure,
    this.delay = Duration.zero,
  });

  List<ExerciseBest> bests;
  AppError? failure;
  final Duration delay;
  int calls = 0;

  @override
  Future<Result<List<ExerciseBest>>> fetchBests(
    List<String> exerciseIds,
  ) async {
    calls++;
    if (delay > Duration.zero) {
      await Future<void>.delayed(delay);
    }
    if (failure != null) {
      return Failure(failure!);
    }
    return Ok(bests);
  }
}
