import 'package:cr_pro/features/history/domain/history_models.dart';
import 'package:cr_pro/features/home/domain/home_insights.dart';
import 'package:cr_pro/features/home/domain/home_insights_calculator.dart';
import 'package:cr_pro/features/routines/domain/routine_template_summary.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('semana', () {
    test('una sesión del domingo 23:50 no cuenta en la semana del lunes', () {
      final now = DateTime(2026, 11, 30, 10); // lunes
      final sunday = _session(
        id: 'sunday',
        start: DateTime(2026, 11, 29, 23, 50),
      );
      final monday = _session(
        id: 'monday',
        start: DateTime(2026, 11, 30, 0, 10),
      );

      final insights = HomeInsightsCalculator.calculate(
        sessions: [monday, sunday],
        templates: const [],
        weeklyGoal: 4,
        now: now,
      );

      expect(insights.sessionsCount, 1);
      expect(insights.trainedDays, [DateTime(2026, 11, 30)]);
      expect(insights.weekStart, DateTime(2026, 11, 30));
    });

    test('una sesión del domingo 23:50 cuenta en la semana del domingo', () {
      final now = DateTime(2026, 11, 29, 12); // domingo
      final sunday = _session(
        id: 'sunday',
        start: DateTime(2026, 11, 29, 23, 50),
      );
      final nextMonday = _session(
        id: 'monday',
        start: DateTime(2026, 11, 30, 0, 10),
      );

      final insights = HomeInsightsCalculator.calculate(
        sessions: [nextMonday, sunday],
        templates: const [],
        weeklyGoal: 4,
        now: now,
      );

      expect(insights.sessionsCount, 1);
      expect(insights.trainedDays, [DateTime(2026, 11, 29)]);
      expect(insights.weekStart, DateTime(2026, 11, 23));
    });

    test('cuenta días únicos y no repite sesiones del mismo día', () {
      final now = DateTime(2026, 11, 30, 20);
      final sessions = [
        _session(id: 'a', start: DateTime(2026, 11, 30, 8)),
        _session(id: 'b', start: DateTime(2026, 11, 30, 18)),
        _session(id: 'c', start: DateTime(2026, 12, 2, 7)),
      ];

      final insights = HomeInsightsCalculator.calculate(
        sessions: sessions,
        templates: const [],
        weeklyGoal: 4,
        now: now,
      );

      expect(insights.sessionsCount, 3);
      expect(insights.trainedDays, [
        DateTime(2026, 11, 30),
        DateTime(2026, 12, 2),
      ]);
    });

    test('weekEnd cubre el último instante del domingo y excluye el lunes', () {
      final now = DateTime(2026, 11, 30, 10); // lunes
      final lastSundayInstant = _session(
        id: 'sunday-end',
        start: DateTime(2026, 12, 6, 23, 59, 59, 999, 999),
      );
      final nextMonday = _session(
        id: 'next-monday',
        start: DateTime(2026, 12, 7),
      );

      final insights = HomeInsightsCalculator.calculate(
        sessions: [lastSundayInstant, nextMonday],
        templates: const [],
        weeklyGoal: 4,
        now: now,
      );

      expect(insights.weekEnd, DateTime(2026, 12, 6, 23, 59, 59, 999, 999));
      expect(insights.sessionsCount, 1);
      expect(insights.trainedDays, [DateTime(2026, 12, 6)]);
    });
  });

  group('recentSessions', () {
    test('devuelve las últimas 3 sesiones, más recientes primero', () {
      final now = DateTime(2026, 12, 10, 10);
      final sessions = [
        _session(
          id: 'oldest',
          start: DateTime(2026, 12, 1, 8),
          durationSeconds: 600,
        ),
        _session(
          id: 'newest',
          start: DateTime(2026, 12, 9, 8),
          durationSeconds: 1800,
        ),
        _session(
          id: 'middle',
          start: DateTime(2026, 12, 5, 8),
          durationSeconds: 1200,
        ),
        _session(
          id: 'second',
          start: DateTime(2026, 12, 8, 8),
          durationSeconds: 900,
        ),
      ];

      final insights = HomeInsightsCalculator.calculate(
        sessions: sessions,
        templates: const [],
        weeklyGoal: 4,
        now: now,
      );

      expect(insights.recentSessions.map((session) => session.id), [
        'newest',
        'second',
        'middle',
      ]);
      expect(insights.recentSessions.first.durationSeconds, 1800);
    });

    test('devuelve solo las sesiones existentes si hay menos de 3', () {
      final now = DateTime(2026, 12, 10, 10);
      final insights = HomeInsightsCalculator.calculate(
        sessions: [
          _session(id: 'a', start: DateTime(2026, 12, 1, 8)),
          _session(id: 'b', start: DateTime(2026, 12, 2, 8)),
        ],
        templates: const [],
        weeklyGoal: 4,
        now: now,
      );

      expect(insights.recentSessions.map((session) => session.id), ['b', 'a']);
    });

    test('calcula series y ejercicios distintos de cada sesión', () {
      final now = DateTime(2026, 12, 10, 10);
      final session = _session(
        id: 'a',
        start: DateTime(2026, 12, 9, 8),
        routineId: 'template-1',
        logs: [_log('e1', 1), _log('e1', 2), _log('e2', 1)],
      );

      final insights = HomeInsightsCalculator.calculate(
        sessions: [session],
        templates: const [],
        weeklyGoal: 4,
        now: now,
      );

      final recent = insights.recentSessions.single;
      expect(recent.routineId, 'template-1');
      expect(recent.setCount, 3);
      expect(recent.exerciseCount, 2);
      expect(recent.improvementsCount, 0);
      expect(recent.topImprovements, isEmpty);
    });
  });

  group('nextRoutine', () {
    test('elige la plantilla nunca entrenada antes que las demás', () {
      final now = DateTime(2026, 12, 10, 10);
      final templates = [
        _template('t1', 'Push'),
        _template('t2', 'Pull'),
        _template('t3', 'Legs'),
      ];
      final sessions = [
        _session(id: 's1', start: DateTime(2026, 12, 1, 8), routineId: 't1'),
        _session(id: 's3', start: DateTime(2026, 12, 5, 8), routineId: 't3'),
      ];

      final insights = HomeInsightsCalculator.calculate(
        sessions: sessions,
        templates: templates,
        weeklyGoal: 4,
        now: now,
      );

      expect(insights.nextRoutine?.id, 't2');
      expect(insights.nextRoutine?.title, 'Pull');
      expect(insights.nextRoutine?.lastTrainedAt, isNull);
      expect(insights.nextRoutine?.avgDurationSeconds, isNull);
    });

    test('elige la plantilla entrenada menos recientemente', () {
      final now = DateTime(2026, 12, 10, 10);
      final templates = [
        _template('t1', 'Push'),
        _template('t2', 'Pull'),
        _template('t3', 'Legs'),
      ];
      final sessions = [
        _session(id: 's1', start: DateTime(2026, 12, 8, 8), routineId: 't1'),
        _session(id: 's2', start: DateTime(2026, 12, 2, 8), routineId: 't2'),
        _session(id: 's3', start: DateTime(2026, 12, 5, 8), routineId: 't3'),
      ];

      final insights = HomeInsightsCalculator.calculate(
        sessions: sessions,
        templates: templates,
        weeklyGoal: 4,
        now: now,
      );

      expect(insights.nextRoutine?.id, 't2');
      expect(insights.nextRoutine?.lastTrainedAt, DateTime(2026, 12, 2, 8));
    });

    test('promedia la duración solo con las sesiones de esa plantilla', () {
      final now = DateTime(2026, 12, 10, 10);
      final templates = [_template('t1', 'Push'), _template('t2', 'Pull')];
      final sessions = [
        _session(
          id: 's1',
          start: DateTime(2026, 12, 1, 8),
          routineId: 't1',
          durationSeconds: 1800,
        ),
        _session(
          id: 's2',
          start: DateTime(2026, 12, 5, 8),
          routineId: 't1',
          durationSeconds: 2400,
        ),
        _session(
          id: 's3',
          start: DateTime(2026, 12, 6, 8),
          routineId: 't2',
          durationSeconds: 3000,
        ),
      ];

      final insights = HomeInsightsCalculator.calculate(
        sessions: sessions,
        templates: templates,
        weeklyGoal: 4,
        now: now,
      );

      expect(insights.nextRoutine?.id, 't1');
      expect(insights.nextRoutine?.avgDurationSeconds, 2100);
    });

    test('sin historial elige la primera plantilla', () {
      final now = DateTime(2026, 12, 10, 10);
      final insights = HomeInsightsCalculator.calculate(
        sessions: const [],
        templates: [_template('t1', 'Push'), _template('t2', 'Pull')],
        weeklyGoal: 4,
        now: now,
      );

      expect(insights.nextRoutine?.id, 't1');
      expect(insights.nextRoutine?.exerciseCount, 3);
    });

    test('sin plantillas devuelve null', () {
      final now = DateTime(2026, 12, 10, 10);
      final insights = HomeInsightsCalculator.calculate(
        sessions: [
          _session(id: 's1', start: DateTime(2026, 12, 1, 8), routineId: 't1'),
        ],
        templates: const [],
        weeklyGoal: 4,
        now: now,
      );

      expect(insights.nextRoutine, isNull);
    });
  });

  group('sesiones sin logs', () {
    test('se ignoran en semana, recientes y siguiente rutina', () {
      final now = DateTime(2026, 12, 10, 10);
      final emptyT1 = _session(
        id: 'empty-t1',
        start: DateTime(2026, 12, 9, 8),
        routineId: 't1',
        durationSeconds: 9999,
        logs: const [],
      );
      final emptyT2 = _session(
        id: 'empty-t2',
        start: DateTime(2026, 12, 9, 9),
        routineId: 't2',
        durationSeconds: 9999,
        logs: const [],
      );
      final realT2 = _session(
        id: 'real-t2',
        start: DateTime(2026, 12, 8, 8),
        routineId: 't2',
        durationSeconds: 1800,
      );

      final insights = HomeInsightsCalculator.calculate(
        sessions: [emptyT1, emptyT2, realT2],
        templates: [_template('t1', 'Push'), _template('t2', 'Pull')],
        weeklyGoal: 4,
        now: now,
      );

      expect(insights.sessionsCount, 1);
      expect(insights.trainedDays, [DateTime(2026, 12, 8)]);
      expect(insights.recentSessions.map((session) => session.id), ['real-t2']);
      expect(insights.nextRoutine?.id, 't1');
      expect(insights.nextRoutine?.lastTrainedAt, isNull);
      expect(insights.nextRoutine?.avgDurationSeconds, isNull);
    });

    test(
      'no alteran la última sesión ni la duración media de la plantilla',
      () {
        final now = DateTime(2026, 12, 10, 10);
        final empty = _session(
          id: 'empty',
          start: DateTime(2026, 12, 9, 8),
          routineId: 't1',
          durationSeconds: 9999,
          logs: const [],
        );
        final real = _session(
          id: 'real',
          start: DateTime(2026, 12, 8, 8),
          routineId: 't1',
          durationSeconds: 1800,
        );

        final insights = HomeInsightsCalculator.calculate(
          sessions: [empty, real],
          templates: [_template('t1', 'Push')],
          weeklyGoal: 4,
          now: now,
        );

        expect(insights.nextRoutine?.id, 't1');
        expect(insights.nextRoutine?.lastTrainedAt, DateTime(2026, 12, 8, 8));
        expect(insights.nextRoutine?.avgDurationSeconds, 1800);
      },
    );
  });

  group('historial vacío', () {
    test('devuelve ceros, listas vacías y la primera plantilla', () {
      final now = DateTime(2026, 12, 10, 10);
      final insights = HomeInsightsCalculator.calculate(
        sessions: const [],
        templates: [_template('t1', 'Push')],
        weeklyGoal: 4,
        now: now,
      );

      expect(insights.sessionsCount, 0);
      expect(insights.trainedDays, isEmpty);
      expect(insights.recentSessions, isEmpty);
      expect(insights.improvements, isEmpty);
      expect(insights.prCount, 0);
      expect(insights.weeklySeries, hasLength(6));
      expect(
        insights.weeklySeries.every((point) => point.improvementsCount == 0),
        isTrue,
      );
      expect(insights.weeklySeries.last.isCurrent, isTrue);
      expect(insights.nextRoutine?.id, 't1');
      expect(insights.weeklyGoal, 4);
      expect(insights.loadedAt, now);
      expect(insights.isStale, isFalse);
    });

    test('sin plantillas tampoco hay siguiente rutina', () {
      final now = DateTime(2026, 12, 10, 10);
      final insights = HomeInsightsCalculator.calculate(
        sessions: const [],
        templates: const [],
        weeklyGoal: 4,
        now: now,
      );

      expect(insights.nextRoutine, isNull);
    });
  });

  test('agrupa una startTime UTC por su fecha y hora local', () {
    final now = DateTime(2026, 11, 29, 12); // domingo local
    final localSunday = DateTime(2026, 11, 29, 23, 50);
    final utcSunday = localSunday.toUtc();

    final insights = HomeInsightsCalculator.calculate(
      sessions: [_session(id: 'utc', start: utcSunday)],
      templates: const [],
      weeklyGoal: 4,
      now: now,
    );

    expect(utcSunday.isUtc, isTrue);
    expect(insights.sessionsCount, 1);
    expect(insights.trainedDays, [DateTime(2026, 11, 29)]);
    final recent = insights.recentSessions.single;
    expect(recent.startTime.isUtc, isFalse);
    expect(recent.startTime, localSunday);
  });

  test('copyWith conserva los datos y actualiza caché y weeklyGoal', () {
    final now = DateTime(2026, 12, 10, 10);
    final insights = HomeInsightsCalculator.calculate(
      sessions: [_session(id: 's1', start: DateTime(2026, 12, 9, 8))],
      templates: const [],
      weeklyGoal: 4,
      now: now,
    );
    final loaded = DateTime(2026, 12, 10, 11);

    final updated = insights.copyWith(
      isStale: true,
      loadedAt: loaded,
      weeklyGoal: 6,
    );

    expect(updated.isStale, isTrue);
    expect(updated.loadedAt, loaded);
    expect(updated.weeklyGoal, 6);
    expect(updated.sessionsCount, insights.sessionsCount);
    expect(updated.recentSessions, insights.recentSessions);

    final unchangedGoal = insights.copyWith(loadedAt: loaded);
    expect(unchangedGoal.weeklyGoal, insights.weeklyGoal);
  });

  group('mejoras semanales', () {
    test('aplica la regla y excluye regresiones y sets nuevos', () {
      final now = DateTime(2026, 12, 10, 10);
      final previous = _session(
        id: 'previous',
        start: DateTime(2026, 12, 8, 8),
        logs: [
          _log('weight-up', 1, weightKg: 40, reps: 8),
          _log('reps-up', 1, weightKg: 40, reps: 8),
          _log('regression', 1, weightKg: 45, reps: 8),
          _log('weight-up-reps-down', 1, weightKg: 40, reps: 8),
          _log('new-set', 1, weightKg: 40, reps: 8),
        ],
      );
      final current = _session(
        id: 'current',
        start: DateTime(2026, 12, 9, 8),
        logs: [
          _log('weight-up', 1, weightKg: 45, reps: 8),
          _log('reps-up', 1, weightKg: 40, reps: 10),
          _log('regression', 1, weightKg: 40, reps: 12),
          _log('weight-up-reps-down', 1, weightKg: 45, reps: 6),
          _log('new-set', 1, weightKg: 40, reps: 8),
          _log('new-set', 2, weightKg: 50, reps: 5),
        ],
      );

      final insights = HomeInsightsCalculator.calculate(
        sessions: [current, previous],
        templates: const [],
        weeklyGoal: 4,
        now: now,
      );

      final byExercise = {
        for (final improvement in insights.improvements)
          improvement.exerciseId: improvement,
      };

      expect(insights.improvements, hasLength(3));
      expect(
        byExercise.keys,
        containsAll(['weight-up', 'reps-up', 'weight-up-reps-down']),
      );
      expect(byExercise.containsKey('regression'), isFalse);
      expect(byExercise.containsKey('new-set'), isFalse);

      expect(byExercise['weight-up']!.deltaWeightKg, 5);
      expect(byExercise['weight-up']!.deltaReps, 0);
      expect(byExercise['weight-up']!.kind, HomeImprovementKind.weight);

      expect(byExercise['reps-up']!.deltaWeightKg, 0);
      expect(byExercise['reps-up']!.deltaReps, 2);
      expect(byExercise['reps-up']!.kind, HomeImprovementKind.reps);

      expect(byExercise['weight-up-reps-down']!.deltaWeightKg, 5);
      expect(byExercise['weight-up-reps-down']!.deltaReps, -2);
      expect(
        byExercise['weight-up-reps-down']!.kind,
        HomeImprovementKind.weight,
      );

      expect(insights.improvements.map((item) => item.exerciseId), [
        'weight-up',
        'weight-up-reps-down',
        'reps-up',
      ]);
      expect(
        insights.improvements.every(
          (item) => item.kind != HomeImprovementKind.muted,
        ),
        isTrue,
      );
    });

    test('por ejercicio elige la serie con mayor delta de peso', () {
      final now = DateTime(2026, 12, 10, 10);
      final previous = _session(
        id: 'previous',
        start: DateTime(2026, 12, 8, 8),
        logs: [
          _log('e1', 1, weightKg: 40, reps: 8),
          _log('e1', 2, weightKg: 40, reps: 8),
        ],
      );
      final current = _session(
        id: 'current',
        start: DateTime(2026, 12, 9, 8),
        logs: [
          _log('e1', 1, weightKg: 42.5, reps: 8),
          _log('e1', 2, weightKg: 45, reps: 8),
        ],
      );

      final insights = HomeInsightsCalculator.calculate(
        sessions: [current, previous],
        templates: const [],
        weeklyGoal: 4,
        now: now,
      );

      final improvement = insights.improvements.single;
      expect(improvement.exerciseId, 'e1');
      expect(improvement.setNumber, 2);
      expect(improvement.previousWeightKg, 40);
      expect(improvement.weightKg, 45);
      expect(improvement.deltaWeightKg, 5);
    });

    test('desempata por delta de reps y luego por número de serie', () {
      final now = DateTime(2026, 12, 10, 10);
      final previous = _session(
        id: 'previous',
        start: DateTime(2026, 12, 8, 8),
        logs: [
          _log('tie-reps', 1, weightKg: 40, reps: 8),
          _log('tie-reps', 2, weightKg: 40, reps: 8),
          _log('tie-set', 1, weightKg: 40, reps: 8),
          _log('tie-set', 2, weightKg: 40, reps: 8),
        ],
      );
      final current = _session(
        id: 'current',
        start: DateTime(2026, 12, 9, 8),
        logs: [
          _log('tie-reps', 1, weightKg: 45, reps: 10),
          _log('tie-reps', 2, weightKg: 45, reps: 12),
          _log('tie-set', 1, weightKg: 45, reps: 10),
          _log('tie-set', 2, weightKg: 45, reps: 10),
        ],
      );

      final insights = HomeInsightsCalculator.calculate(
        sessions: [current, previous],
        templates: const [],
        weeklyGoal: 4,
        now: now,
      );

      final byExercise = {
        for (final improvement in insights.improvements)
          improvement.exerciseId: improvement,
      };
      expect(byExercise['tie-reps']!.setNumber, 2);
      expect(byExercise['tie-reps']!.deltaReps, 4);
      expect(byExercise['tie-set']!.setNumber, 1);
    });

    test('compara contra la sesión inmediatamente anterior del ejercicio', () {
      final now = DateTime(2026, 12, 10, 10);
      final sessions = [
        _session(
          id: 'older',
          start: DateTime(2026, 11, 10, 8),
          logs: [_log('e1', 1, weightKg: 40, reps: 8)],
        ),
        _session(
          id: 'previous',
          start: DateTime(2026, 12, 1, 8),
          logs: [_log('e1', 1, weightKg: 50, reps: 8)],
        ),
        _session(
          id: 'current',
          start: DateTime(2026, 12, 8, 8),
          logs: [_log('e1', 1, weightKg: 45, reps: 8)],
        ),
      ];

      final insights = HomeInsightsCalculator.calculate(
        sessions: sessions,
        templates: const [],
        weeklyGoal: 4,
        now: now,
      );

      expect(insights.improvements, isEmpty);
    });

    test(
      'compara contra la sesión anterior aunque sea de varias semanas atrás',
      () {
        final now = DateTime(2026, 12, 10, 10);
        final sessions = [
          _session(
            id: 'older',
            start: DateTime(2026, 11, 10, 8),
            logs: [_log('e1', 1, weightKg: 40, reps: 8)],
          ),
          _session(
            id: 'current',
            start: DateTime(2026, 12, 8, 8),
            logs: [_log('e1', 1, weightKg: 45, reps: 8)],
          ),
        ];

        final insights = HomeInsightsCalculator.calculate(
          sessions: sessions,
          templates: const [],
          weeklyGoal: 4,
          now: now,
        );

        final improvement = insights.improvements.single;
        expect(improvement.comparisonDate, DateTime(2026, 11, 10, 8));
        expect(improvement.previousWeightKg, 40);
        expect(improvement.weightKg, 45);
      },
    );

    test('marca récords de peso y reps solo en las mejoras de la semana', () {
      final now = DateTime(2026, 12, 10, 10);
      final sessions = [
        _session(
          id: 'dec-1',
          start: DateTime(2026, 12, 1, 8),
          logs: [
            _log('pr-weight', 1, weightKg: 40, reps: 8),
            _log('pr-reps', 1, weightKg: 40, reps: 8),
            _log('no-pr', 1, weightKg: 45, reps: 8),
            _log('old-pr', 1, weightKg: 40, reps: 8),
            _log('equal', 1, weightKg: 40, reps: 8),
          ],
        ),
        _session(
          id: 'dec-4',
          start: DateTime(2026, 12, 4, 8),
          logs: [
            _log('pr-weight', 1, weightKg: 45, reps: 8),
            _log('pr-reps', 1, weightKg: 45, reps: 8),
            _log('no-pr', 1, weightKg: 40, reps: 8),
            _log('old-pr', 1, weightKg: 55, reps: 8),
            _log('equal', 1, weightKg: 40, reps: 8),
          ],
        ),
        _session(
          id: 'current',
          start: DateTime(2026, 12, 8, 8),
          logs: [
            _log('pr-weight', 1, weightKg: 50, reps: 8),
            _log('pr-reps', 1, weightKg: 45, reps: 10),
            _log('no-pr', 1, weightKg: 42.5, reps: 8),
            _log('equal', 1, weightKg: 40, reps: 8),
          ],
        ),
      ];

      final insights = HomeInsightsCalculator.calculate(
        sessions: sessions,
        templates: const [],
        weeklyGoal: 4,
        now: now,
      );

      final byExercise = {
        for (final improvement in insights.improvements)
          improvement.exerciseId: improvement,
      };

      expect(insights.improvements, hasLength(3));
      expect(byExercise['pr-weight']!.deltaWeightKg, 5);
      expect(byExercise['pr-weight']!.isPr, isTrue);
      expect(byExercise['pr-reps']!.deltaWeightKg, 0);
      expect(byExercise['pr-reps']!.deltaReps, 2);
      expect(byExercise['pr-reps']!.isPr, isTrue);
      expect(byExercise['no-pr']!.deltaWeightKg, 2.5);
      expect(byExercise['no-pr']!.isPr, isFalse);
      expect(byExercise.containsKey('equal'), isFalse);
      expect(byExercise.containsKey('old-pr'), isFalse);
      expect(insights.improvements.map((item) => item.exerciseId), [
        'pr-weight',
        'no-pr',
        'pr-reps',
      ]);
      expect(insights.prCount, 2);
    });
  });

  group('weeklySeries', () {
    test(
      'devuelve 6 semanas, marca la actual y cuenta ejercicios distintos',
      () {
        final now = DateTime(2026, 12, 10, 10);
        final sessions = [
          _session(
            id: 'week-1-current',
            start: DateTime(2026, 11, 3, 8),
            logs: [
              _log('a', 1, weightKg: 45, reps: 8),
              _log('b', 1, weightKg: 40, reps: 8),
            ],
          ),
          _session(
            id: 'week-1-base',
            start: DateTime(2026, 10, 27, 8),
            logs: [_log('a', 1, weightKg: 40, reps: 8)],
          ),
          _session(
            id: 'week-3-current',
            start: DateTime(2026, 11, 17, 8),
            logs: [_log('b', 1, weightKg: 45, reps: 8)],
          ),
          _session(
            id: 'week-5-base',
            start: DateTime(2026, 12, 1, 8),
            logs: [
              _log('c', 1, weightKg: 40, reps: 8),
              _log('d', 1, weightKg: 40, reps: 8),
            ],
          ),
          _session(
            id: 'week-6-a',
            start: DateTime(2026, 12, 8, 8),
            logs: [
              _log('c', 1, weightKg: 45, reps: 8),
              _log('d', 1, weightKg: 45, reps: 8),
            ],
          ),
          _session(
            id: 'week-6-b',
            start: DateTime(2026, 12, 9, 8),
            logs: [_log('c', 1, weightKg: 50, reps: 8)],
          ),
        ];

        final insights = HomeInsightsCalculator.calculate(
          sessions: sessions,
          templates: const [],
          weeklyGoal: 4,
          now: now,
        );

        expect(insights.weeklySeries.map((point) => point.weekStart), [
          DateTime(2026, 11, 2),
          DateTime(2026, 11, 9),
          DateTime(2026, 11, 16),
          DateTime(2026, 11, 23),
          DateTime(2026, 11, 30),
          DateTime(2026, 12, 7),
        ]);
        expect(insights.weeklySeries.map((point) => point.improvementsCount), [
          1,
          0,
          1,
          0,
          0,
          2,
        ]);
        expect(insights.weeklySeries.map((point) => point.isCurrent), [
          false,
          false,
          false,
          false,
          false,
          true,
        ]);
      },
    );
  });

  group('recentSessions mejoras', () {
    test('calcula top 2 y cuenta ejercicios distintos sin regresiones', () {
      final now = DateTime(2026, 12, 10, 10);
      final sessions = [
        _session(
          id: 'previous',
          start: DateTime(2026, 12, 1, 8),
          logs: [
            _log('e1', 1, weightKg: 40, reps: 8),
            _log('e2', 1, weightKg: 40, reps: 8),
            _log('e3', 1, weightKg: 40, reps: 8),
            _log('e4', 1, weightKg: 45, reps: 8),
            _log('e5', 1, weightKg: 40, reps: 8),
          ],
        ),
        _session(
          id: 'recent',
          start: DateTime(2026, 12, 9, 8),
          logs: [
            _log('e1', 1, weightKg: 45, reps: 8),
            _log('e2', 1, weightKg: 40, reps: 10),
            _log('e3', 1, weightKg: 42.5, reps: 6),
            _log('e4', 1, weightKg: 40, reps: 12),
            _log('e5', 2, weightKg: 50, reps: 5),
          ],
        ),
      ];

      final insights = HomeInsightsCalculator.calculate(
        sessions: sessions,
        templates: const [],
        weeklyGoal: 4,
        now: now,
      );

      final recent = insights.recentSessions.first;
      expect(recent.id, 'recent');
      expect(recent.improvementsCount, 3);
      expect(recent.topImprovements, hasLength(2));
      expect(recent.topImprovements.map((item) => item.exerciseId), [
        'e1',
        'e3',
      ]);
      expect(
        recent.topImprovements.every(
          (item) => item.kind != HomeImprovementKind.muted,
        ),
        isTrue,
      );

      final previous = insights.recentSessions[1];
      expect(previous.id, 'previous');
      expect(previous.improvementsCount, 0);
      expect(previous.topImprovements, isEmpty);

      expect(insights.improvements.map((item) => item.exerciseId), [
        'e1',
        'e3',
        'e2',
      ]);
      expect(
        insights.improvements.every(
          (item) => item.kind != HomeImprovementKind.muted,
        ),
        isTrue,
      );
    });
  });

  test('HomeImprovement calcula deltas y tipo', () {
    final improvement = HomeImprovement(
      exerciseId: 'e1',
      exerciseName: 'Press de banca',
      setNumber: 1,
      previousWeightKg: 40,
      previousReps: 8,
      weightKg: 45,
      reps: 8,
      comparisonDate: DateTime(2026, 12, 1),
      sessionId: 's1',
    );

    expect(improvement.deltaWeightKg, 5);
    expect(improvement.deltaReps, 0);
    expect(improvement.kind, HomeImprovementKind.weight);

    final repsImprovement = HomeImprovement(
      exerciseId: 'e1',
      exerciseName: 'Press de banca',
      setNumber: 1,
      previousWeightKg: 40,
      previousReps: 8,
      weightKg: 40,
      reps: 10,
      comparisonDate: DateTime(2026, 12, 1),
      sessionId: 's1',
    );

    expect(repsImprovement.deltaWeightKg, 0);
    expect(repsImprovement.deltaReps, 2);
    expect(repsImprovement.kind, HomeImprovementKind.reps);

    final regression = HomeImprovement(
      exerciseId: 'e1',
      exerciseName: 'Press de banca',
      setNumber: 1,
      previousWeightKg: 45,
      previousReps: 8,
      weightKg: 40,
      reps: 12,
      comparisonDate: DateTime(2026, 12, 1),
      sessionId: 's1',
    );

    expect(regression.deltaWeightKg, -5);
    expect(regression.deltaReps, 4);
    expect(regression.kind, HomeImprovementKind.muted);
  });
}

WorkoutSessionDetail _session({
  required String id,
  required DateTime start,
  String? routineId,
  int durationSeconds = 1800,
  List<WorkoutLogEntry>? logs,
}) {
  final entries = logs ?? [_log('e1', 1)];
  return WorkoutSessionDetail(
    summary: WorkoutSessionSummary(
      id: id,
      title: 'Entrenamiento',
      routineId: routineId,
      startTime: start,
      durationSeconds: durationSeconds,
      tonnageKg: 0,
      setCount: entries.length,
    ),
    logs: entries,
  );
}

WorkoutLogEntry _log(
  String exerciseId,
  int setNumber, {
  double weightKg = 40,
  int reps = 8,
}) {
  return WorkoutLogEntry(
    exerciseId: exerciseId,
    exerciseName: 'Ejercicio $exerciseId',
    setNumber: setNumber,
    weightKg: weightKg,
    reps: reps,
    completedAt: DateTime(2026, 12, 9, 8, setNumber),
  );
}

RoutineTemplateSummary _template(String id, String title) {
  return RoutineTemplateSummary(
    id: id,
    title: title,
    exerciseCount: 3,
    updatedAt: DateTime(2026, 11, 1),
  );
}
