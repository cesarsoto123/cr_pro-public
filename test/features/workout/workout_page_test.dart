import 'dart:async';

import 'package:cr_pro/app/theme.dart';
import 'package:cr_pro/core/errors/app_error.dart';
import 'package:cr_pro/core/result/result.dart';
import 'package:cr_pro/core/services/notification_providers.dart';
import 'package:cr_pro/features/auth/data/auth_providers.dart';
import 'package:cr_pro/features/auth/domain/user_profile.dart';
import 'package:cr_pro/features/auth/domain/user_role.dart';
import 'package:cr_pro/features/auth/domain/weight_unit.dart';
import 'package:cr_pro/features/auth/presentation/session_controller.dart';
import 'package:cr_pro/features/exercises/data/exercise_providers.dart';
import 'package:cr_pro/features/home/data/home_insights_cache.dart';
import 'package:cr_pro/features/home/data/home_providers.dart';
import 'package:cr_pro/features/home/domain/home_insights.dart';
import 'package:cr_pro/features/home/domain/home_repository.dart';
import 'package:cr_pro/features/home/presentation/home_controller.dart';
import 'package:cr_pro/features/routines/data/routine_providers.dart';
import 'package:cr_pro/features/routines/domain/routine_exercise.dart';
import 'package:cr_pro/features/routines/domain/routine_target_set.dart';
import 'package:cr_pro/features/routines/domain/routine_template.dart';
import 'package:cr_pro/features/workout/data/exercise_bests_providers.dart';
import 'package:cr_pro/features/workout/data/finish_providers.dart';
import 'package:cr_pro/features/workout/data/workout_providers.dart';
import 'package:cr_pro/features/workout/domain/exercise_best.dart';
import 'package:cr_pro/features/workout/domain/exercise_bests_repository.dart';
import 'package:cr_pro/features/workout/domain/finish_models.dart';
import 'package:cr_pro/features/workout/domain/workout_models.dart';
import 'package:cr_pro/features/workout/presentation/widgets/finish_summary_sheet.dart';
import 'package:cr_pro/features/workout/presentation/widgets/rest_timer_bar.dart';
import 'package:cr_pro/features/workout/presentation/workout_controller.dart';
import 'package:cr_pro/features/workout/presentation/workout_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../auth/fake_auth_repository.dart';
import '../exercises/fake_exercise_repository.dart';
import '../routines/fake_routine_repository.dart';
import 'fake_active_session_repository.dart';
import 'fake_finish_repository.dart';
import 'fake_ghost_repository.dart';
import 'fake_notification_scheduler.dart';

const UserProfile _profile = UserProfile(
  id: 'user-1',
  email: 'cliente@example.com',
  displayName: 'Cliente Demo',
  role: UserRole.client,
  preferredUnit: WeightUnit.kg,
  isActive: true,
);

void main() {
  testWidgets('muestra el set activo y completa una serie con descanso', (
    tester,
  ) async {
    final environment = await _pumpWorkout(
      tester,
      session: _session(
        exercises: [
          _exercise(
            sets: const [ActiveSet(setNumber: 1, weightKg: 60, reps: 10)],
          ),
        ],
      ),
    );

    expect(find.text('Press de banca'), findsOneWidget);
    expect(find.byKey(const Key('workout_set_label_e1_1')), findsOneWidget);
    expect(find.byKey(const Key('workout_weight_e1_1')), findsOneWidget);
    final cardBottom = tester
        .getBottomLeft(find.byKey(const Key('workout_exercise_e1')))
        .dy;
    final addExerciseTop = tester
        .getTopLeft(find.byKey(const Key('workout_add_exercise')))
        .dy;
    expect(addExerciseTop, greaterThanOrEqualTo(cardBottom));
    expect(find.byType(FloatingActionButton), findsNothing);
    expect(find.byKey(const Key('workout_reps_e1_1')), findsOneWidget);
    final check = tester.widget<IconButton>(
      find.byKey(const Key('workout_done_e1_1')),
    );
    expect(check.onPressed, isNotNull);

    await tester.tap(find.byKey(const Key('workout_done_e1_1')));
    await tester.pump();
    await tester.pump();

    expect(find.byType(RestTimerBar), findsOneWidget);
    expect(environment.scheduler.scheduled, hasLength(1));

    final restBefore = environment
        .sessions
        .session!
        .exercises
        .single
        .sets
        .single
        .restEndsAtMs!;
    await tester.tap(find.byKey(const Key('workout_rest_plus_e1_1')));
    await tester.pump();
    await tester.pump();
    expect(
      environment.sessions.session!.exercises.single.sets.single.restEndsAtMs,
      restBefore + 30000,
    );

    await tester.tap(find.byKey(const Key('workout_rest_skip_e1_1')));
    await tester.pump();
    await tester.pump();

    expect(find.byType(RestTimerBar), findsNothing);
    expect(find.text('Descanso completado'), findsNothing);
  });

  testWidgets('avisa si las notificaciones están desactivadas', (tester) async {
    await _pumpWorkout(
      tester,
      session: _session(
        exercises: [
          _exercise(sets: const [ActiveSet(setNumber: 1, reps: 10)]),
        ],
      ),
      notificationPermission: false,
    );

    expect(
      find.byKey(const Key('notification_permission_notice')),
      findsOneWidget,
    );
    expect(find.textContaining('Activa las notificaciones'), findsOneWidget);
  });

  testWidgets('solo muestra el descanso futuro más reciente', (tester) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final environment = await _pumpWorkout(
      tester,
      session: _session(
        startedAtMs: now - 600000,
        exercises: [
          _exercise(
            sets: [
              ActiveSet(
                setNumber: 1,
                weightKg: 40,
                reps: 8,
                completed: true,
                completedAtMs: now - 90000,
                restEndsAtMs: now - 5000,
              ),
            ],
          ),
          _exercise(
            exerciseId: 'e2',
            name: 'Sentadilla',
            sets: [
              ActiveSet(
                setNumber: 1,
                weightKg: 80,
                reps: 8,
                completed: true,
                completedAtMs: now - 30000,
                restEndsAtMs: now + 60000,
              ),
            ],
          ),
        ],
      ),
    );

    expect(environment.sessions.session, isNotNull);
    expect(find.byType(RestTimerBar), findsOneWidget);
    expect(find.byKey(const Key('rest_timer_bar_e2_1')), findsOneWidget);
    expect(find.byKey(const Key('rest_timer_bar_e1_1')), findsNothing);
    expect(find.text('Descanso completado'), findsNothing);
  });

  testWidgets('finalizar guarda, limpia la sesión, la caché y vuelve a home', (
    tester,
  ) async {
    final cache = _FakeHomeInsightsCache();
    final homeRepository = _FakeHomeRepository();
    final environment = await _pumpWorkout(
      tester,
      session: _session(
        exercises: [
          _exercise(
            sets: const [
              ActiveSet(setNumber: 1, weightKg: 50, reps: 8, completed: true),
            ],
          ),
        ],
      ),
      cache: cache,
      homeRepository: homeRepository,
    );

    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(WorkoutPage)),
    );
    expect(container.read(sessionProvider).profile, isNotNull);
    final subscription = container.listen(
      homeInsightsControllerProvider,
      (_, _) {},
      fireImmediately: true,
    );
    addTearDown(subscription.close);
    await container.read(homeInsightsControllerProvider.future);
    expect(homeRepository.calls, 1);

    await tester.tap(find.byKey(const Key('workout_finish')));
    await tester.pumpAndSettle();

    expect(find.text('Tu sesión'), findsOneWidget);
    expect(find.byType(FinishSummarySheet), findsOneWidget);

    await tester.tap(find.byKey(const Key('finish_save')));
    await tester.pumpAndSettle();

    expect(find.text('home-screen'), findsOneWidget);
    expect(find.text('Entrenamiento guardado'), findsOneWidget);
    expect(find.text('Ver resumen'), findsOneWidget);
    expect(environment.sessions.session, isNull);
    expect(cache.cleared, contains(_profile.id));
    expect(environment.finish.lastRequest?.choice, FinishChoice.saveValues);
    expect(homeRepository.calls, 2);
  });

  testWidgets('avisa de series con 0 lb antes de finalizar', (tester) async {
    final environment = await _pumpWorkout(
      tester,
      session: _session(
        exercises: [
          _exercise(
            sets: const [
              ActiveSet(setNumber: 1, weightKg: 0, reps: 10, completed: true),
            ],
          ),
        ],
      ),
    );

    await tester.tap(find.byKey(const Key('workout_finish')));
    await tester.pumpAndSettle();

    expect(find.text('Series sin peso'), findsOneWidget);
    await tester.tap(find.byKey(const Key('zero_weight_review')));
    await tester.pumpAndSettle();

    expect(find.byType(FinishSummarySheet), findsNothing);
    expect(environment.finish.lastRequest, isNull);

    await tester.tap(find.byKey(const Key('workout_finish')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('zero_weight_confirm')));
    await tester.pumpAndSettle();

    expect(find.byType(FinishSummarySheet), findsOneWidget);
  });

  testWidgets('un fallo al guardar mantiene el resumen y permite reintentar', (
    tester,
  ) async {
    final environment = await _pumpWorkout(
      tester,
      session: _session(
        exercises: [
          _exercise(
            sets: const [
              ActiveSet(setNumber: 1, weightKg: 50, reps: 8, completed: true),
            ],
          ),
        ],
      ),
      finishResult: const Failure(NetworkError('Sin conexión')),
    );

    await tester.tap(find.byKey(const Key('workout_finish')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('finish_save')));
    await tester.pumpAndSettle();

    expect(find.byType(FinishSummarySheet), findsOneWidget);
    expect(find.text('Sin conexión'), findsOneWidget);
    expect(find.text('home-screen'), findsNothing);
    expect(environment.sessions.session, isNotNull);

    environment.finish.result = const Ok(
      FinishResult(sessionId: 'saved-session'),
    );
    await tester.tap(find.byKey(const Key('finish_save')));
    await tester.pumpAndSettle();

    expect(find.text('home-screen'), findsOneWidget);
    expect(environment.sessions.session, isNull);
  });

  testWidgets(
    'no se puede descartar el resumen mientras guarda y la navegación llega',
    (tester) async {
      final cache = _FakeHomeInsightsCache();
      final finish = _PendingFinishRepository();
      final environment = await _pumpWorkout(
        tester,
        session: _session(
          exercises: [
            _exercise(
              sets: const [
                ActiveSet(setNumber: 1, weightKg: 50, reps: 8, completed: true),
              ],
            ),
          ],
        ),
        cache: cache,
        finishRepository: finish,
      );

      await tester.tap(find.byKey(const Key('workout_finish')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('finish_save')));
      await tester.pump();

      expect(find.byType(FinishSummarySheet), findsOneWidget);
      expect(environment.finish.lastRequest, isNotNull);

      // Barrier tap and system back must be ignored while saving.
      await tester.tapAt(const Offset(8, 8));
      await tester.pump();
      await tester.binding.handlePopRoute();
      await tester.pump();

      expect(find.byType(FinishSummarySheet), findsOneWidget);
      expect(find.text('home-screen'), findsNothing);

      finish.completer.complete(
        const Ok(FinishResult(sessionId: 'saved-session')),
      );
      await tester.pumpAndSettle();

      expect(find.text('home-screen'), findsOneWidget);
      expect(cache.cleared, contains(_profile.id));
    },
  );

  testWidgets('descartar pide confirmación y vuelve a home', (tester) async {
    final environment = await _pumpWorkout(
      tester,
      session: _session(
        exercises: [
          _exercise(
            sets: const [ActiveSet(setNumber: 1, weightKg: 60, reps: 10)],
          ),
        ],
      ),
    );

    await tester.tap(find.byKey(const Key('workout_close')));
    await tester.pumpAndSettle();

    expect(find.text('Descartar entrenamiento'), findsOneWidget);
    expect(find.text('Continuar entrenando'), findsOneWidget);

    await tester.tap(find.text('Descartar y salir'));
    await tester.pumpAndSettle();

    expect(find.text('home-screen'), findsOneWidget);
    expect(environment.sessions.session, isNull);
    expect(environment.scheduler.cancelAllCalled, isTrue);
  });

  testWidgets('atrás no descarta: vuelve a home y conserva la sesión', (
    tester,
  ) async {
    final environment = await _pumpWorkout(
      tester,
      session: _session(
        exercises: [
          _exercise(
            sets: const [ActiveSet(setNumber: 1, weightKg: 60, reps: 10)],
          ),
        ],
      ),
    );

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text('home-screen'), findsOneWidget);
    expect(environment.sessions.session, isNotNull);
  });

  testWidgets('atrás con historial vuelve a la pantalla anterior', (
    tester,
  ) async {
    final environment = await _pumpWorkout(
      tester,
      session: _session(
        exercises: [
          _exercise(
            sets: const [ActiveSet(setNumber: 1, weightKg: 60, reps: 10)],
          ),
        ],
      ),
    );

    environment.router.go('/home');
    await tester.pumpAndSettle();
    environment.router.push('/workout');
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text('home-screen'), findsOneWidget);
    expect(environment.sessions.session, isNotNull);
  });

  testWidgets('borrar la serie que descansa quita la barra y renumera', (
    tester,
  ) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final environment = await _pumpWorkout(
      tester,
      session: _session(
        exercises: [
          _exercise(
            sets: [
              ActiveSet(
                setNumber: 1,
                weightKg: 60,
                reps: 10,
                completed: true,
                completedAtMs: now,
                restEndsAtMs: now + 60000,
              ),
              const ActiveSet(setNumber: 2, weightKg: 65, reps: 8),
            ],
          ),
        ],
      ),
    );

    expect(find.byType(RestTimerBar), findsOneWidget);

    await tester.drag(
      find.byKey(const Key('workout_set_label_e1_1')),
      const Offset(-500, 0),
    );
    await tester.pumpAndSettle();

    expect(find.byType(RestTimerBar), findsNothing);
    expect(
      environment.scheduler.cancelled,
      contains((exerciseId: 'e1', setNumber: 1)),
    );
    final sets = environment.sessions.session!.exercises.single.sets;
    expect(sets, hasLength(1));
    expect(sets.single.setNumber, 1);
    expect(sets.single.weightKg, 65);
  });

  testWidgets('long-press en el nombre abre el modo de ordenar', (
    tester,
  ) async {
    await _pumpWorkout(tester, session: _reorderSession());

    await tester.longPress(find.text('Press de banca'));
    await tester.pumpAndSettle();

    expect(find.text('Ordenar ejercicios'), findsOneWidget);
    expect(find.text('Listo'), findsOneWidget);
    expect(find.byKey(const Key('workout_reorder_row_e1')), findsOneWidget);
    expect(find.byKey(const Key('workout_reorder_row_e2')), findsOneWidget);
    expect(find.byKey(const Key('workout_exercise_e1')), findsNothing);
    expect(find.byKey(const Key('workout_finish')), findsNothing);
    expect(find.byKey(const Key('workout_add_exercise')), findsNothing);

    await tester.tap(find.text('Listo'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('workout_exercise_e1')), findsOneWidget);
    expect(find.byKey(const Key('workout_finish')), findsOneWidget);
  });

  testWidgets('arrastrar el handle cambia el orden', (tester) async {
    final environment = await _pumpWorkout(tester, session: _reorderSession());

    await tester.longPress(find.text('Press de banca'));
    await tester.pumpAndSettle();

    final handle = find.byKey(const Key('workout_reorder_handle_e1'));
    final gesture = await tester.startGesture(tester.getCenter(handle));
    await tester.pump(const Duration(milliseconds: 100));
    await gesture.moveBy(const Offset(0, 40));
    await tester.pump(const Duration(milliseconds: 200));
    await gesture.moveBy(const Offset(0, 35));
    await tester.pump(const Duration(milliseconds: 200));
    await gesture.up();
    await tester.pumpAndSettle();

    final ids = environment.sessions.session!.exercises
        .map((exercise) => exercise.exerciseId)
        .toList();
    expect(ids, ['e2', 'e1', 'e3']);
  });

  testWidgets('atrás sale del modo sin navegar ni descartar', (tester) async {
    final environment = await _pumpWorkout(tester, session: _reorderSession());

    await tester.longPress(find.text('Press de banca'));
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('workout_exercise_e1')), findsOneWidget);
    expect(find.text('home-screen'), findsNothing);
    expect(environment.sessions.session, isNotNull);
  });

  testWidgets('el descanso se oculta al ordenar y vuelve al salir', (
    tester,
  ) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await _pumpWorkout(
      tester,
      session: _session(
        exercises: [
          _exercise(
            sets: [
              ActiveSet(
                setNumber: 1,
                weightKg: 60,
                reps: 10,
                completed: true,
                completedAtMs: now,
                restEndsAtMs: now + 60000,
              ),
            ],
          ),
          _exercise(
            exerciseId: 'e2',
            name: 'Sentadilla',
            sortOrder: 2,
            sets: const [ActiveSet(setNumber: 1, weightKg: 80, reps: 8)],
          ),
        ],
      ),
    );

    expect(find.byType(RestTimerBar), findsOneWidget);

    await tester.longPress(find.text('Press de banca'));
    await tester.pumpAndSettle();
    expect(find.byType(RestTimerBar), findsNothing);

    await tester.tap(find.text('Listo'));
    await tester.pumpAndSettle();
    expect(find.byType(RestTimerBar), findsOneWidget);
  });

  testWidgets('sin sesión activa muestra el mensaje que usa la notificación', (
    tester,
  ) async {
    await _pumpWorkout(tester, session: null);

    expect(find.text('No hay una sesión activa.'), findsOneWidget);
    expect(find.text('Iniciar entrenamiento'), findsOneWidget);
  });

  testWidgets('finalizar una sesión vacía pide descartarla', (tester) async {
    final environment = await _pumpWorkout(
      tester,
      session: _session(exercises: const []),
    );

    expect(find.byKey(const Key('workout_add_exercise')), findsOneWidget);

    await tester.tap(find.byKey(const Key('workout_finish')));
    await tester.pumpAndSettle();

    expect(find.text('Sesión vacía'), findsOneWidget);

    await tester.tap(find.text('Descartar'));
    await tester.pumpAndSettle();

    expect(find.text('home-screen'), findsOneWidget);
    expect(environment.sessions.session, isNull);
  });

  testWidgets(
    'una plantilla sin series completadas no ofrece guardar plantilla',
    (tester) async {
      final environment = await _pumpWorkout(
        tester,
        session: _session(
          routineId: 't1',
          title: 'Empuje',
          exercises: [
            _exercise(
              sets: const [ActiveSet(setNumber: 1, weightKg: 60, reps: 10)],
            ),
          ],
        ),
        templates: [_template()],
      );

      await tester.tap(find.byKey(const Key('workout_finish')));
      await tester.pumpAndSettle();

      expect(find.text('Sesión sin series completadas'), findsOneWidget);
      expect(find.text('Guardar como plantilla'), findsNothing);

      await tester.tap(find.text('Descartar'));
      await tester.pumpAndSettle();

      expect(find.text('home-screen'), findsOneWidget);
      expect(environment.sessions.session, isNull);
      expect(environment.finish.lastRequest, isNull);
    },
  );

  testWidgets('una sesión libre sin series completadas sí ofrece plantilla', (
    tester,
  ) async {
    await _pumpWorkout(
      tester,
      session: _session(
        exercises: [
          _exercise(
            sets: const [ActiveSet(setNumber: 1, weightKg: 60, reps: 10)],
          ),
        ],
      ),
    );

    await tester.tap(find.byKey(const Key('workout_finish')));
    await tester.pumpAndSettle();

    expect(find.text('Guardar como plantilla'), findsOneWidget);
    expect(find.text('Continuar entrenando'), findsOneWidget);

    await tester.tap(find.text('Continuar entrenando'));
    await tester.pumpAndSettle();

    expect(find.byType(WorkoutPage), findsOneWidget);
    expect(find.text('home-screen'), findsNothing);
  });

  testWidgets('si la plantilla no existe permite guardar solo el historial', (
    tester,
  ) async {
    final environment = await _pumpWorkout(
      tester,
      session: _session(
        routineId: 'plantilla-eliminada',
        title: 'Empuje',
        exercises: [
          _exercise(
            sets: const [
              ActiveSet(setNumber: 1, weightKg: 60, reps: 10, completed: true),
            ],
          ),
        ],
      ),
      finishResult: const Failure(
        ValidationError('La plantilla ya no existe.'),
      ),
    );

    await tester.tap(find.byKey(const Key('workout_finish')));
    await tester.pumpAndSettle();

    // El historial se guarda siempre: una plantilla eliminada no bloquea.
    expect(find.byType(FinishSummarySheet), findsOneWidget);
    expect(find.byKey(const Key('finish_template_warning')), findsOneWidget);
    expect(find.text('Guardar solo el entrenamiento'), findsOneWidget);
    expect(find.text('Actualizar solo los valores'), findsNothing);
    expect(find.text('Actualizar la plantilla completa'), findsNothing);

    await tester.tap(find.byKey(const Key('finish_save')));
    await tester.pumpAndSettle();

    // Un fallo de red sigue mostrando el error sin cerrar el resumen.
    expect(find.byType(FinishSummarySheet), findsOneWidget);
    expect(find.text('La plantilla ya no existe.'), findsOneWidget);
    expect(find.byKey(const Key('finish_discard')), findsOneWidget);

    environment.finish.result = const Ok(
      FinishResult(sessionId: 'saved-session'),
    );
    await tester.tap(find.byKey(const Key('finish_save')));
    await tester.pumpAndSettle();

    expect(environment.finish.lastRequest?.choice, FinishChoice.saveValues);
    expect(environment.finish.lastRequest?.routineId, isNull);
    expect(find.text('home-screen'), findsOneWidget);
  });

  testWidgets(
    'un fallo de red conserva las opciones y el vínculo de plantilla',
    (tester) async {
      final environment = await _pumpWorkout(
        tester,
        session: _session(
          routineId: 't1',
          title: 'Empuje',
          exercises: [
            _exercise(
              sets: const [
                ActiveSet(
                  setNumber: 1,
                  weightKg: 60,
                  reps: 10,
                  completed: true,
                ),
              ],
            ),
          ],
        ),
        routineRepository: _NetworkFailingRoutineRepository(),
      );

      await tester.tap(find.byKey(const Key('workout_finish')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('finish_template_warning')), findsOneWidget);
      expect(find.text('Actualizar solo los valores'), findsOneWidget);
      expect(find.text('Guardar solo el entrenamiento'), findsNothing);

      await tester.tap(find.byKey(const Key('finish_save')));
      await tester.pumpAndSettle();

      expect(
        environment.finish.lastRequest?.choice,
        FinishChoice.updateTemplateValues,
      );
      expect(environment.finish.lastRequest?.routineId, 't1');
      expect(find.text('home-screen'), findsOneWidget);
    },
  );

  testWidgets(
    'doble toque de finalizar consulta la plantilla una vez y usa lo último',
    (tester) async {
      final routines = _DelayedRoutineRepository(
        templates: [_template(sets: 2)],
      );
      await _pumpWorkout(
        tester,
        session: _session(
          routineId: 't1',
          title: 'Empuje',
          exercises: [
            _exercise(
              sets: const [
                ActiveSet(
                  setNumber: 1,
                  weightKg: 60,
                  reps: 10,
                  completed: true,
                ),
                ActiveSet(setNumber: 2, weightKg: 60, reps: 8),
              ],
            ),
          ],
        ),
        routineRepository: routines,
      );

      await tester.tap(find.byKey(const Key('workout_finish')));
      await tester.tap(find.byKey(const Key('workout_finish')));
      await tester.pump();

      expect(routines.fetchCalls, 1);
      final finishButton = tester.widget<IconButton>(
        find.byKey(const Key('workout_finish')),
      );
      expect(finishButton.onPressed, isNull);

      final container = ProviderScope.containerOf(
        tester.element(find.byType(WorkoutPage)),
      );
      await container.read(workoutProvider.notifier).toggleSet('e1', 2, true);
      await tester.pump();

      routines.completer.complete(Ok(_template(sets: 2)));
      await tester.pumpAndSettle();

      final sheet = tester.widget<FinishSummarySheet>(
        find.byType(FinishSummarySheet),
      );
      final completed = sheet.session.exercises.single.sets
          .where((set) => set.completed)
          .length;
      expect(completed, 2);

      await tester.tap(find.byKey(const Key('finish_discard')));
      await tester.pumpAndSettle();
    },
  );

  testWidgets('mientras prepara el resumen no se puede descartar', (
    tester,
  ) async {
    final routines = _DelayedRoutineRepository(templates: [_template(sets: 1)]);
    await _pumpWorkout(
      tester,
      session: _session(
        routineId: 't1',
        title: 'Empuje',
        exercises: [
          _exercise(
            sets: const [
              ActiveSet(setNumber: 1, weightKg: 60, reps: 10, completed: true),
            ],
          ),
        ],
      ),
      routineRepository: routines,
    );

    await tester.tap(find.byKey(const Key('workout_finish')));
    await tester.pump();

    final close = tester.widget<IconButton>(
      find.byKey(const Key('workout_close')),
    );
    expect(close.onPressed, isNull);

    await tester.tap(find.byKey(const Key('workout_close')));
    await tester.pump();

    expect(find.text('Descartar entrenamiento'), findsNothing);

    routines.completer.complete(Ok(_template(sets: 1)));
    await tester.pumpAndSettle();

    expect(find.byType(FinishSummarySheet), findsOneWidget);

    await tester.tap(find.byKey(const Key('finish_discard')));
    await tester.pumpAndSettle();
  });

  testWidgets(
    'al finalizar cancela los descansos antes de cargar la plantilla',
    (tester) async {
      final routines = _DelayedRoutineRepository(
        templates: [_template(sets: 1)],
      );
      final environment = await _pumpWorkout(
        tester,
        session: _session(
          routineId: 't1',
          title: 'Empuje',
          exercises: [
            _exercise(
              sets: const [
                ActiveSet(
                  setNumber: 1,
                  weightKg: 60,
                  reps: 10,
                  completed: true,
                ),
              ],
            ),
          ],
        ),
        routineRepository: routines,
      );

      await tester.tap(find.byKey(const Key('workout_finish')));
      await tester.pump();

      expect(environment.scheduler.cancelAllCalled, isTrue);

      routines.completer.complete(Ok(_template(sets: 1)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('finish_discard')));
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'si se desmarca la última serie durante la carga no abre el resumen',
    (tester) async {
      final routines = _DelayedRoutineRepository(
        templates: [_template(sets: 1)],
      );
      await _pumpWorkout(
        tester,
        session: _session(
          routineId: 't1',
          title: 'Empuje',
          exercises: [
            _exercise(
              sets: const [
                ActiveSet(
                  setNumber: 1,
                  weightKg: 60,
                  reps: 10,
                  completed: true,
                ),
              ],
            ),
          ],
        ),
        routineRepository: routines,
      );

      await tester.tap(find.byKey(const Key('workout_finish')));
      await tester.pump();

      final container = ProviderScope.containerOf(
        tester.element(find.byType(WorkoutPage)),
      );
      await container.read(workoutProvider.notifier).toggleSet('e1', 1, false);
      await tester.pump();

      routines.completer.complete(Ok(_template(sets: 1)));
      await tester.pumpAndSettle();

      expect(find.byType(FinishSummarySheet), findsNothing);
      expect(find.text('Sesión sin series completadas'), findsOneWidget);

      await tester.tap(find.text('Descartar'));
      await tester.pumpAndSettle();

      expect(find.text('home-screen'), findsOneWidget);
    },
  );

  testWidgets(
    'una plantilla con cambios estructurales usa la opción completa',
    (tester) async {
      final environment = await _pumpWorkout(
        tester,
        session: _session(
          routineId: 't1',
          title: 'Empuje',
          exercises: [
            _exercise(
              sets: const [
                ActiveSet(
                  setNumber: 1,
                  weightKg: 60,
                  reps: 10,
                  completed: true,
                ),
                ActiveSet(setNumber: 2, weightKg: 60, reps: 8),
              ],
            ),
          ],
        ),
        templates: [_template(sets: 1)],
      );

      await tester.tap(find.byKey(const Key('workout_finish')));
      await tester.pumpAndSettle();

      expect(find.text('Actualizar la plantilla completa'), findsOneWidget);
      await tester.tap(find.byKey(const Key('finish_save')));
      await tester.pumpAndSettle();

      expect(
        environment.finish.lastRequest?.choice,
        FinishChoice.updateTemplateFull,
      );
    },
  );

  testWidgets('una plantilla sin cambios estructurales usa solo los valores', (
    tester,
  ) async {
    final environment = await _pumpWorkout(
      tester,
      session: _session(
        routineId: 't1',
        title: 'Empuje',
        exercises: [
          _exercise(
            sets: const [
              ActiveSet(setNumber: 1, weightKg: 60, reps: 10, completed: true),
            ],
          ),
        ],
      ),
      templates: [_template(sets: 1)],
    );

    await tester.tap(find.byKey(const Key('workout_finish')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('finish_template_equal_helper')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('finish_save')));
    await tester.pumpAndSettle();

    expect(
      environment.finish.lastRequest?.choice,
      FinishChoice.updateTemplateValues,
    );
  });

  testWidgets('eliminar un ejercicio lo quita y cancela su descanso', (
    tester,
  ) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final environment = await _pumpWorkout(
      tester,
      session: _session(
        exercises: [
          _exercise(
            sets: [
              ActiveSet(
                setNumber: 1,
                weightKg: 60,
                reps: 10,
                completed: true,
                completedAtMs: now,
                restEndsAtMs: now + 60000,
              ),
            ],
          ),
          _exercise(
            exerciseId: 'e2',
            name: 'Sentadilla',
            sortOrder: 2,
            sets: const [ActiveSet(setNumber: 1, weightKg: 80, reps: 8)],
          ),
        ],
      ),
    );

    await tester.tap(find.byKey(const Key('workout_exercise_menu_e1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('workout_exercise_delete_e1')));
    await tester.pumpAndSettle();

    expect(find.text('Eliminar ejercicio'), findsOneWidget);
    await tester.tap(find.byKey(const Key('workout_delete_exercise_confirm')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('workout_exercise_e1')), findsNothing);
    expect(find.byKey(const Key('workout_exercise_e2')), findsOneWidget);
    expect(environment.sessions.session!.exercises.map((e) => e.exerciseId), [
      'e2',
    ]);
    expect(
      environment.scheduler.cancelled,
      contains((exerciseId: 'e1', setNumber: 1)),
    );
  });

  testWidgets('reemplazar un ejercicio conserva sus series', (tester) async {
    final environment = await _pumpWorkout(
      tester,
      session: _session(
        exercises: [
          _exercise(
            sets: const [ActiveSet(setNumber: 1, weightKg: 60, reps: 10)],
          ),
        ],
      ),
    );

    await tester.tap(find.byKey(const Key('workout_exercise_menu_e1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('workout_exercise_replace_e1')));
    await tester.pumpAndSettle();

    expect(find.text('Elegir ejercicio'), findsOneWidget);
    await tester.tap(find.byKey(const Key('exercise_pick_e2')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('workout_exercise_e1')), findsNothing);
    expect(find.byKey(const Key('workout_exercise_e2')), findsOneWidget);
    expect(find.text('Sentadilla libre'), findsOneWidget);
    expect(find.byKey(const Key('workout_reps_e2_1')), findsOneWidget);
    expect(environment.sessions.session!.exercises.single.exerciseId, 'e2');
    expect(environment.sessions.session!.exercises.single.sets.single.reps, 10);
  });
}

class _PermissionNotifier extends NotificationPermissionController {
  _PermissionNotifier(this.value);

  final bool? value;

  @override
  bool? build() => value;
}

class _WorkoutEnvironment {
  _WorkoutEnvironment({
    required this.sessions,
    required this.scheduler,
    required this.finish,
    required this.cache,
    required this.router,
  });

  final FakeActiveSessionRepository sessions;
  final FakeNotificationScheduler scheduler;
  final FakeFinishRepository finish;
  final _FakeHomeInsightsCache cache;
  final GoRouter router;
}

Future<_WorkoutEnvironment> _pumpWorkout(
  WidgetTester tester, {
  required ActiveSession? session,
  Result<FinishResult> finishResult = const Ok(
    FinishResult(sessionId: 'saved-session'),
  ),
  List<RoutineTemplate> templates = const [],
  FakeFinishRepository? finishRepository,
  FakeRoutineRepository? routineRepository,
  _FakeHomeInsightsCache? cache,
  _FakeHomeRepository? homeRepository,
  bool? notificationPermission,
}) async {
  final sessions = FakeActiveSessionRepository()..session = session;
  final scheduler = FakeNotificationScheduler();
  final finish =
      finishRepository ?? (FakeFinishRepository()..result = finishResult);
  final routines =
      routineRepository ?? FakeRoutineRepository(templates: templates);
  final auth = FakeAuthRepository(
    profile: _profile,
    initialUserId: _profile.id,
  );
  addTearDown(auth.dispose);
  final homeCache = cache ?? _FakeHomeInsightsCache();

  final router = GoRouter(
    initialLocation: '/workout',
    routes: [
      GoRoute(path: '/workout', builder: (_, _) => const WorkoutPage()),
      GoRoute(
        path: '/workout/start',
        builder: (_, _) => const Scaffold(body: Text('start-screen')),
      ),
      GoRoute(
        path: '/home',
        builder: (_, _) => const Scaffold(body: Text('home-screen')),
      ),
      GoRoute(
        path: '/history',
        builder: (_, _) => const Scaffold(body: Text('history-screen')),
      ),
      GoRoute(
        path: '/history/:id',
        builder: (_, state) =>
            Scaffold(body: Text('detail-${state.pathParameters['id']}')),
      ),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        activeSessionRepositoryProvider.overrideWithValue(sessions),
        notificationSchedulerProvider.overrideWithValue(scheduler),
        ghostRepositoryProvider.overrideWithValue(FakeGhostRepository()),
        exerciseRepositoryProvider.overrideWithValue(FakeExerciseRepository()),
        authRepositoryProvider.overrideWithValue(auth),
        finishRepositoryProvider.overrideWithValue(finish),
        routineRepositoryProvider.overrideWithValue(routines),
        exerciseBestsRepositoryProvider.overrideWithValue(
          _FakeExerciseBestsRepository(),
        ),
        homeInsightsCacheProvider.overrideWithValue(homeCache),
        if (homeRepository != null)
          homeRepositoryProvider.overrideWithValue(homeRepository),
        if (notificationPermission != null)
          notificationPermissionProvider.overrideWith(
            () => _PermissionNotifier(notificationPermission),
          ),
      ],
      child: MaterialApp.router(theme: AppTheme.dark, routerConfig: router),
    ),
  );

  await tester.pump();
  await tester.pump();

  return _WorkoutEnvironment(
    sessions: sessions,
    scheduler: scheduler,
    finish: finish,
    cache: homeCache,
    router: router,
  );
}

ActiveSession _session({
  String? routineId,
  String title = 'Entrenamiento libre',
  List<ActiveExercise> exercises = const [],
  int? startedAtMs,
}) {
  return ActiveSession(
    clientSessionId: 'session-1',
    title: title,
    routineId: routineId,
    userId: 'user-1',
    startedAtMs: startedAtMs ?? 1000,
    exercises: exercises,
  );
}

ActiveExercise _exercise({
  String exerciseId = 'e1',
  String name = 'Press de banca',
  int sortOrder = 1,
  required List<ActiveSet> sets,
}) {
  return ActiveExercise(
    exerciseId: exerciseId,
    name: name,
    sortOrder: sortOrder,
    sets: sets,
  );
}

ActiveSession _reorderSession() {
  return _session(
    exercises: [
      _exercise(sets: const [ActiveSet(setNumber: 1, weightKg: 60, reps: 10)]),
      _exercise(
        exerciseId: 'e2',
        name: 'Sentadilla',
        sortOrder: 2,
        sets: const [ActiveSet(setNumber: 1, weightKg: 80, reps: 8)],
      ),
      _exercise(
        exerciseId: 'e3',
        name: 'Peso muerto',
        sortOrder: 3,
        sets: const [ActiveSet(setNumber: 1, weightKg: 100, reps: 5)],
      ),
    ],
  );
}

RoutineTemplate _template({int sets = 1}) {
  return RoutineTemplate(
    id: 't1',
    title: 'Empuje',
    updatedAt: DateTime(2026, 11, 28),
    exercises: [
      RoutineExercise(
        exerciseId: 'e1',
        exerciseName: 'Press de banca',
        sortOrder: 1,
        sets: [
          for (var index = 0; index < sets; index++)
            RoutineTargetSet(
              setNumber: index + 1,
              targetWeightKg: 60,
              targetReps: 10,
              restSeconds: 90,
            ),
        ],
      ),
    ],
  );
}

class _PendingFinishRepository extends FakeFinishRepository {
  final Completer<Result<FinishResult>> completer =
      Completer<Result<FinishResult>>();

  @override
  Future<Result<FinishResult>> finish(FinishRequest request) {
    lastRequest = request;
    return completer.future;
  }
}

class _NetworkFailingRoutineRepository extends FakeRoutineRepository {
  @override
  Future<Result<RoutineTemplate>> fetchTemplate(String id) async {
    return const Failure(NetworkError());
  }
}

class _DelayedRoutineRepository extends FakeRoutineRepository {
  _DelayedRoutineRepository({super.templates});

  final Completer<Result<RoutineTemplate>> completer =
      Completer<Result<RoutineTemplate>>();
  int fetchCalls = 0;

  @override
  Future<Result<RoutineTemplate>> fetchTemplate(String id) {
    fetchCalls++;
    return completer.future;
  }
}

class _FakeHomeInsightsCache implements HomeInsightsCache {
  final List<String> cleared = [];

  @override
  Future<HomeInsights?> read(String userId) async => null;

  @override
  Future<void> write(String userId, HomeInsights insights) async {}

  @override
  Future<void> clear(String userId) async {
    cleared.add(userId);
  }
}

class _FakeHomeRepository implements HomeRepository {
  int calls = 0;

  @override
  Future<Result<HomeInsights>> fetchInsights({
    required String userId,
    required int weeklyGoal,
    required DateTime now,
    bool forceRefresh = false,
  }) async {
    calls++;
    return Ok(_insights(weeklyGoal: weeklyGoal));
  }
}

class _FakeExerciseBestsRepository implements ExerciseBestsRepository {
  @override
  Future<Result<List<ExerciseBest>>> fetchBests(
    List<String> exerciseIds,
  ) async {
    return const Ok([]);
  }
}

HomeInsights _insights({int weeklyGoal = 4}) {
  final weekStart = DateTime(2026, 11, 23);
  return HomeInsights(
    weekStart: weekStart,
    weekEnd: weekStart.add(const Duration(days: 7)),
    weeklyGoal: weeklyGoal,
    sessionsCount: 0,
    trainedDays: const [],
    recentSessions: const [],
    improvements: const [],
    prCount: 0,
    weeklySeries: const [],
    loadedAt: DateTime(2026, 11, 29, 10),
  );
}
