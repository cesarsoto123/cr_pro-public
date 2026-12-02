import 'dart:async';

import 'package:cr_pro/app/theme.dart';
import 'package:cr_pro/core/services/notification_providers.dart';
import 'package:cr_pro/features/auth/data/auth_providers.dart';
import 'package:cr_pro/features/workout/data/workout_providers.dart';
import 'package:cr_pro/features/workout/domain/workout_models.dart';
import 'package:cr_pro/features/workout/presentation/widgets/rest_timer_bar.dart';
import 'package:cr_pro/features/workout/presentation/workout_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../auth/fake_auth_repository.dart';
import 'fake_active_session_repository.dart';
import 'fake_notification_scheduler.dart';

const int _nowMs = 1700000000000;

void main() {
  setUpAll(() async {
    await _loadFont('Archivo', 'assets/fonts/archivo/Archivo-Variable.ttf');
    await _loadFont('Inter', 'assets/fonts/inter/Inter-Variable.ttf');
  });

  group('RestTimerBar', () {
    testWidgets('muestra el tiempo restante y la barra de progreso', (
      tester,
    ) async {
      await _pumpBar(
        tester,
        set: const ActiveSet(
          setNumber: 2,
          completed: true,
          restSeconds: 90,
          restEndsAtMs: _nowMs + 30000,
        ),
      );

      expect(find.text('00:30'), findsOneWidget);
      expect(find.byKey(const Key('rest_timer_bar_e1_2')), findsOneWidget);
      final bar = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      );
      expect(bar.value, closeTo(1 / 3, 0.001));
    });

    testWidgets('la barra usa el total ajustado y no salta al 100%', (
      tester,
    ) async {
      await _pumpBar(
        tester,
        set: const ActiveSet(
          setNumber: 2,
          completed: true,
          completedAtMs: _nowMs - 60000,
          restSeconds: 90,
          restEndsAtMs: _nowMs + 60000,
        ),
      );

      final bar = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      );
      expect(bar.value, closeTo(0.5, 0.001));
    });

    testWidgets('los botones -30 s, +30 s y Saltar llaman a sus callbacks', (
      tester,
    ) async {
      var minusCalls = 0;
      var plusCalls = 0;
      var skipCalls = 0;

      await _pumpBar(
        tester,
        set: const ActiveSet(
          setNumber: 2,
          completed: true,
          restSeconds: 90,
          restEndsAtMs: _nowMs + 45000,
        ),
        onMinus30: () => minusCalls++,
        onPlus30: () => plusCalls++,
        onSkip: () => skipCalls++,
      );

      await tester.tap(find.byKey(const Key('workout_rest_minus_e1_2')));
      await tester.tap(find.byKey(const Key('workout_rest_plus_e1_2')));
      await tester.tap(find.byKey(const Key('workout_rest_skip_e1_2')));
      await tester.pump();

      expect(minusCalls, 1);
      expect(plusCalls, 1);
      expect(skipCalls, 1);
    });

    testWidgets('los controles cumplen el mínimo táctil de 44 px', (
      tester,
    ) async {
      await _pumpBar(
        tester,
        set: const ActiveSet(
          setNumber: 2,
          completed: true,
          restSeconds: 90,
          restEndsAtMs: _nowMs + 45000,
        ),
      );

      for (final key in const [
        'workout_rest_minus_e1_2',
        'workout_rest_plus_e1_2',
        'workout_rest_skip_e1_2',
      ]) {
        final size = tester.getSize(find.byKey(Key(key)));
        expect(size.width, greaterThanOrEqualTo(44), reason: key);
        expect(size.height, greaterThanOrEqualTo(44), reason: key);
      }
    });

    testWidgets('los controles exponen SemanticsAction.tap y lo ejecutan', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      try {
        var minusCalls = 0;
        var plusCalls = 0;
        var skipCalls = 0;

        await _pumpBar(
          tester,
          set: const ActiveSet(
            setNumber: 2,
            completed: true,
            restSeconds: 90,
            restEndsAtMs: _nowMs + 45000,
          ),
          onMinus30: () => minusCalls++,
          onPlus30: () => plusCalls++,
          onSkip: () => skipCalls++,
        );

        const keys = <Key>[
          Key('workout_rest_minus_e1_2'),
          Key('workout_rest_plus_e1_2'),
          Key('workout_rest_skip_e1_2'),
        ];
        final nodes = <Key, SemanticsNode>{
          for (final key in keys) key: tester.semantics.find(find.byKey(key)),
        };

        for (final entry in nodes.entries) {
          expect(
            entry.value.getSemanticsData().hasAction(SemanticsAction.tap),
            isTrue,
            reason: '${entry.key} debe exponer SemanticsAction.tap',
          );
        }

        for (final key in keys) {
          final node = nodes[key]!;
          node.owner!.performAction(node.id, SemanticsAction.tap);
        }
        await tester.pump();

        expect(minusCalls, 1);
        expect(plusCalls, 1);
        expect(skipCalls, 1);
      } finally {
        semantics.dispose();
      }
    });

    testWidgets('respeta 320 dp con texto 1.3x sin encoger el temporizador', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await _pumpBar(
        tester,
        set: const ActiveSet(
          setNumber: 2,
          completed: true,
          restSeconds: 90,
          restEndsAtMs: _nowMs + 30000,
        ),
      );

      expect(tester.takeException(), isNull);
      expect(
        find.descendant(
          of: find.byType(RestTimerBar),
          matching: find.byType(FittedBox),
        ),
        findsNothing,
      );

      for (final key in const [
        'workout_rest_minus_e1_2',
        'workout_rest_plus_e1_2',
        'workout_rest_skip_e1_2',
      ]) {
        final size = tester.getSize(find.byKey(Key(key)));
        expect(size.width, greaterThanOrEqualTo(44), reason: key);
        expect(size.height, greaterThanOrEqualTo(44), reason: key);
      }

      final label = find.text('00:30');
      final text = tester.widget<Text>(label);
      expect(text.style?.fontSize, 16);

      final painter = TextPainter(
        text: TextSpan(text: text.data, style: text.style),
        textDirection: TextDirection.ltr,
        textScaler: const TextScaler.linear(1.3),
      )..layout();
      final painted = tester.getSize(label);
      expect(painted.width, greaterThanOrEqualTo(painter.width - 4));
    });

    testWidgets('expone semántica del descanso y de cada control', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      try {
        await _pumpBar(
          tester,
          set: const ActiveSet(
            setNumber: 2,
            completed: true,
            restSeconds: 90,
            restEndsAtMs: _nowMs + 45000,
          ),
        );

        final node = tester.getSemantics(
          find.byKey(const Key('rest_timer_semantics_e1_2')),
        );
        expect(node.label, 'Descanso');
        expect(node.value, 'Quedan 45 segundos');
        expect(find.bySemanticsLabel('Descanso'), findsOneWidget);
        expect(find.bySemanticsLabel('00:45'), findsNothing);

        expect(find.bySemanticsLabel('Quitar 30 segundos'), findsOneWidget);
        expect(find.bySemanticsLabel('Agregar 30 segundos'), findsOneWidget);
        expect(find.bySemanticsLabel('Saltar descanso'), findsOneWidget);
      } finally {
        semantics.dispose();
      }
    });

    testWidgets('no pinta nada al completarse el descanso', (tester) async {
      await _pumpBar(
        tester,
        set: const ActiveSet(
          setNumber: 2,
          completed: true,
          restSeconds: 90,
          restEndsAtMs: _nowMs - 5000,
        ),
      );

      expect(find.textContaining('Descanso'), findsNothing);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(find.text('Descanso completado'), findsNothing);
    });

    testWidgets('no pinta nada si el set no tiene descanso activo', (
      tester,
    ) async {
      await _pumpBar(
        tester,
        set: const ActiveSet(setNumber: 2, completed: true, restSeconds: 90),
      );

      expect(find.textContaining('Descanso'), findsNothing);
      expect(find.byType(LinearProgressIndicator), findsNothing);
    });

    testWidgets('tolera un descanso sin duración configurada', (tester) async {
      await _pumpBar(
        tester,
        set: const ActiveSet(
          setNumber: 2,
          completed: true,
          restSeconds: 0,
          restEndsAtMs: _nowMs + 30000,
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('00:30'), findsOneWidget);
      final bar = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      );
      expect(bar.value, 0);
    });
  });

  group('WorkoutController.skipRest', () {
    late FakeActiveSessionRepository sessions;
    late FakeNotificationScheduler scheduler;
    late ProviderContainer container;

    late FakeAuthRepository auth;

    setUp(() {
      auth = FakeAuthRepository(initialUserId: 'user-1');
      sessions = FakeActiveSessionRepository();
      scheduler = FakeNotificationScheduler();
      container = ProviderContainer(
        overrides: [
          activeSessionRepositoryProvider.overrideWithValue(sessions),
          notificationSchedulerProvider.overrideWithValue(scheduler),
          authRepositoryProvider.overrideWithValue(auth),
        ],
      );
    });

    tearDown(() {
      container.dispose();
      auth.dispose();
    });

    test(
      'termina el descanso, cancela la notificación y guarda la sesión',
      () async {
        final restEnd =
            DateTime.now().millisecondsSinceEpoch +
            const Duration(minutes: 1).inMilliseconds;
        sessions.session = _sessionWithRest(restEndsAtMs: restEnd);
        await container.read(workoutProvider.future);
        final controller = container.read(workoutProvider.notifier);

        final before = DateTime.now().millisecondsSinceEpoch;
        await controller.skipRest('e1', 1);
        final after = DateTime.now().millisecondsSinceEpoch;

        final stateSet = container
            .read(workoutProvider)
            .value!
            .exercises
            .single
            .sets
            .first;
        expect(stateSet.completed, isTrue);
        expect(stateSet.restEndsAtMs, isNotNull);
        expect(stateSet.restEndsAtMs!, inInclusiveRange(before, after));
        expect(stateSet.restEndsAtMs!, lessThan(restEnd));

        expect(sessions.saveCount, 1);
        expect(
          sessions.session!.exercises.single.sets.first.restEndsAtMs,
          stateSet.restEndsAtMs,
        );
        expect(
          sessions.session!.exercises.single.sets.last.restEndsAtMs,
          isNull,
        );
        expect(scheduler.cancelled, contains((exerciseId: 'e1', setNumber: 1)));
      },
    );

    test(
      'una actualización concurrente durante la cancelación no se pierde',
      () async {
        final gatedScheduler = _GatedNotificationScheduler();
        final gatedAuth = FakeAuthRepository(initialUserId: 'user-1');
        final gatedContainer = ProviderContainer(
          overrides: [
            activeSessionRepositoryProvider.overrideWithValue(sessions),
            notificationSchedulerProvider.overrideWithValue(gatedScheduler),
            authRepositoryProvider.overrideWithValue(gatedAuth),
          ],
        );
        addTearDown(gatedContainer.dispose);
        addTearDown(gatedAuth.dispose);

        final restEnd =
            DateTime.now().millisecondsSinceEpoch +
            const Duration(minutes: 1).inMilliseconds;
        sessions.session = _sessionWithRest(restEndsAtMs: restEnd);
        await gatedContainer.read(workoutProvider.future);
        final controller = gatedContainer.read(workoutProvider.notifier);

        final skipFuture = controller.skipRest('e1', 1);
        await gatedScheduler.cancelStarted.future;

        await controller.toggleSet('e1', 2, true);

        gatedScheduler.release.complete();
        await skipFuture;

        final sets = gatedContainer
            .read(workoutProvider)
            .value!
            .exercises
            .single
            .sets;
        final after = DateTime.now().millisecondsSinceEpoch;

        expect(sets.last.completed, isTrue);
        expect(sets.last.restEndsAtMs, isNotNull);
        expect(sets.last.restEndsAtMs!, greaterThan(after));
        expect(sets.first.restEndsAtMs, isNot(restEnd));
        expect(sets.first.restEndsAtMs ?? 0, lessThanOrEqualTo(after));
        expect(gatedScheduler.scheduled, hasLength(1));
        expect(gatedScheduler.scheduled.single.setNumber, 2);
        expect(
          gatedScheduler.cancelled,
          contains((exerciseId: 'e1', setNumber: 1)),
        );
        expect(sessions.saveCount, 2);
      },
    );

    test('sin sesión activa no guarda ni cancela', () async {
      await container.read(workoutProvider.future);

      await container.read(workoutProvider.notifier).skipRest('e1', 1);

      expect(sessions.saveCount, 0);
      expect(scheduler.cancelled, isEmpty);
    });

    test('ignora un ejercicio desconocido', () async {
      final restEnd =
          DateTime.now().millisecondsSinceEpoch +
          const Duration(minutes: 1).inMilliseconds;
      sessions.session = _sessionWithRest(restEndsAtMs: restEnd);
      await container.read(workoutProvider.future);

      await container.read(workoutProvider.notifier).skipRest('missing', 1);

      expect(sessions.saveCount, 0);
      expect(scheduler.cancelled, isEmpty);
      expect(
        container
            .read(workoutProvider)
            .value!
            .exercises
            .single
            .sets
            .first
            .restEndsAtMs,
        restEnd,
      );
    });

    test('ignora una serie desconocida', () async {
      final restEnd =
          DateTime.now().millisecondsSinceEpoch +
          const Duration(minutes: 1).inMilliseconds;
      sessions.session = _sessionWithRest(restEndsAtMs: restEnd);
      await container.read(workoutProvider.future);

      await container.read(workoutProvider.notifier).skipRest('e1', 99);

      expect(sessions.saveCount, 0);
      expect(scheduler.cancelled, isEmpty);
      expect(
        container
            .read(workoutProvider)
            .value!
            .exercises
            .single
            .sets
            .first
            .restEndsAtMs,
        restEnd,
      );
    });

    test('no crea un descanso vencido si no había descanso activo', () async {
      sessions.session = _sessionWithRest(restEndsAtMs: null);
      await container.read(workoutProvider.future);

      await container.read(workoutProvider.notifier).skipRest('e1', 1);

      expect(sessions.saveCount, 0);
      expect(scheduler.cancelled, isEmpty);
      expect(
        container
            .read(workoutProvider)
            .value!
            .exercises
            .single
            .sets
            .first
            .restEndsAtMs,
        isNull,
      );
    });
  });
}

Future<void> _pumpBar(
  WidgetTester tester, {
  required ActiveSet set,
  int nowMs = _nowMs,
  VoidCallback? onMinus30,
  VoidCallback? onPlus30,
  VoidCallback? onSkip,
}) {
  return tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      home: Scaffold(
        body: Center(
          child: RestTimerBar(
            exerciseId: 'e1',
            set: set,
            nowMs: nowMs,
            onMinus30: onMinus30 ?? () {},
            onPlus30: onPlus30 ?? () {},
            onSkip: onSkip ?? () {},
          ),
        ),
      ),
    ),
  );
}

ActiveSession _sessionWithRest({required int? restEndsAtMs}) {
  final now = DateTime.now().millisecondsSinceEpoch;
  return ActiveSession(
    clientSessionId: 'session-rest',
    title: 'Entrenamiento libre',
    userId: 'user-1',
    startedAtMs: now - 120000,
    exercises: [
      ActiveExercise(
        exerciseId: 'e1',
        name: 'Press de banca',
        sortOrder: 1,
        sets: [
          ActiveSet(
            setNumber: 1,
            clientSetId: 'set-1',
            weightKg: 40,
            reps: 8,
            completed: restEndsAtMs != null,
            restSeconds: 90,
            restEndsAtMs: restEndsAtMs,
          ),
          const ActiveSet(
            setNumber: 2,
            clientSetId: 'set-2',
            weightKg: 40,
            reps: 8,
          ),
        ],
      ),
    ],
  );
}

class _GatedNotificationScheduler extends FakeNotificationScheduler {
  final Completer<void> cancelStarted = Completer<void>();
  final Completer<void> release = Completer<void>();
  bool _gated = false;

  @override
  Future<void> cancelRestTimer({
    required String sessionId,
    required String exerciseId,
    required int setNumber,
  }) async {
    if (!_gated) {
      _gated = true;
      cancelStarted.complete();
      await release.future;
    }
    await super.cancelRestTimer(
      sessionId: sessionId,
      exerciseId: exerciseId,
      setNumber: setNumber,
    );
  }
}

Future<void> _loadFont(String family, String asset) async {
  final loader = FontLoader(family)..addFont(rootBundle.load(asset));
  await loader.load();
}
