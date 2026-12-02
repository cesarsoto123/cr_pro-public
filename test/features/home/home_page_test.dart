import 'dart:async';

import 'package:cr_pro/app/design/app_colors.dart';
import 'package:cr_pro/app/theme.dart';
import 'package:cr_pro/core/errors/app_error.dart';
import 'package:cr_pro/core/services/notification_providers.dart';
import 'package:cr_pro/features/auth/data/auth_providers.dart';
import 'package:cr_pro/features/auth/domain/user_profile.dart';
import 'package:cr_pro/features/auth/domain/user_role.dart';
import 'package:cr_pro/features/auth/domain/weight_unit.dart';
import 'package:cr_pro/features/exercises/domain/catalog_data.dart';
import 'package:cr_pro/features/exercises/presentation/catalog_controller.dart';
import 'package:cr_pro/features/home/domain/home_insights.dart';
import 'package:cr_pro/features/home/presentation/home_controller.dart';
import 'package:cr_pro/features/home/presentation/home_page.dart';
import 'package:cr_pro/features/home/presentation/widgets/mini_trend.dart';
import 'package:cr_pro/features/home/presentation/widgets/recent_session_card.dart';
import 'package:cr_pro/features/home/presentation/widgets/week_line.dart';
import 'package:cr_pro/features/routines/data/routine_providers.dart';
import 'package:cr_pro/features/routines/domain/routine_exercise.dart';
import 'package:cr_pro/features/routines/domain/routine_template.dart';
import 'package:cr_pro/features/routines/domain/routine_template_summary.dart';
import 'package:cr_pro/features/routines/presentation/template_list_controller.dart';
import 'package:cr_pro/features/workout/data/workout_providers.dart';
import 'package:cr_pro/features/workout/domain/workout_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../auth/fake_auth_repository.dart';
import '../routines/fake_routine_repository.dart';
import '../workout/fake_active_session_repository.dart';
import '../workout/fake_notification_scheduler.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadAppFonts();
  });

  testWidgets(
    'la home muestra la semana, los últimos 3 entrenos y el siguiente',
    (tester) async {
      final harness = _Harness(insights: _insights());

      await _pumpHome(tester, harness);

      expect(find.text('Hola, César'), findsOneWidget);
      expect(find.text('Semana 48 · 23–29 nov'), findsOneWidget);
      expect(find.byKey(const Key('week_line')), findsOneWidget);
      expect(find.byKey(const Key('week_line_trend')), findsOneWidget);
      expect(find.text('3/4'), findsOneWidget);
      expect(find.text('+2 mejoras'), findsOneWidget);

      expect(find.text('Últimos 3 entrenos'), findsOneWidget);
      expect(find.text('Ver todos'), findsOneWidget);
      expect(find.byKey(const Key('recent_session_s1')), findsOneWidget);
      expect(find.byKey(const Key('recent_session_s2')), findsOneWidget);
      expect(find.byKey(const Key('recent_session_s3')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('recent_session_s1')),
          matching: find.text('Empuje'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('recent_session_s1')),
          matching: find.text('Hoy'),
        ),
        findsOneWidget,
      );
      expect(find.text('53 min · 9 series · 3 ejercicios'), findsOneWidget);
      expect(find.text('Press banca +5 lb'), findsOneWidget);
      expect(find.text('Sentadilla +2 reps'), findsOneWidget);
      expect(find.text('+1 más'), findsOneWidget);
      expect(find.byKey(const Key('recent_repeat_s1')), findsOneWidget);
      expect(find.byKey(const Key('recent_repeat_s3')), findsNothing);

      expect(find.byKey(const Key('next_workout_card')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('next_workout_card')),
          matching: find.text('Tirón'),
        ),
        findsOneWidget,
      );
      expect(find.text('4 ejercicios · ~50 min'), findsOneWidget);
      expect(find.byKey(const Key('next_start')), findsOneWidget);
      expect(find.byKey(const Key('next_choose')), findsOneWidget);

      expect(find.byKey(const Key('app_nav_home_active')), findsOneWidget);
      expect(find.byKey(const Key('app_nav_train')), findsOneWidget);
    },
  );

  testWidgets(
    'sin sesiones y con plantillas, el estado vacío ofrece Empezar y Crear rutina',
    (tester) async {
      final harness = _Harness(insights: _insights(withSessions: false));

      await _pumpHome(tester, harness);

      expect(find.text('Tu primer entrenamiento'), findsOneWidget);
      expect(find.byKey(const Key('home_empty_start')), findsOneWidget);
      expect(find.byKey(const Key('home_empty_create')), findsOneWidget);
      expect(find.text('Empezar'), findsOneWidget);
      expect(find.text('Crear rutina'), findsOneWidget);
      expect(find.text('Sesión vacía'), findsNothing);
      expect(find.byKey(const Key('next_workout_card')), findsNothing);
      expect(find.text('Crea tu primera rutina'), findsNothing);

      await tester.tap(find.byKey(const Key('home_empty_create')));
      await tester.pumpAndSettle();
      expect(find.text('template-new'), findsOneWidget);

      harness.router.pop();
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('home_empty_start')));
      await tester.pumpAndSettle();

      expect(harness.sessions.session?.routineId, 't2');
      expect(find.text('workout-screen'), findsOneWidget);
    },
  );

  testWidgets(
    'sin sesiones ni plantillas, el estado vacío ofrece Crear rutina y Sesión vacía',
    (tester) async {
      final harness = _Harness(
        insights: _insights(withSessions: false, withNext: false),
      );

      await _pumpHome(tester, harness);

      expect(find.text('Tu primer entrenamiento'), findsOneWidget);
      expect(find.byKey(const Key('home_empty_create')), findsOneWidget);
      expect(find.byKey(const Key('home_empty_freestyle')), findsOneWidget);
      expect(find.text('Empezar'), findsNothing);
      expect(find.byKey(const Key('home_empty_start')), findsNothing);
      expect(find.text('Crear rutina'), findsOneWidget);
      expect(find.text('Sesión vacía'), findsOneWidget);
      expect(find.byKey(const Key('next_workout_card')), findsNothing);
      expect(find.text('Crea tu primera rutina'), findsNothing);

      await tester.tap(find.byKey(const Key('home_empty_freestyle')));
      await tester.pumpAndSettle();

      expect(harness.sessions.session?.title, 'Entrenamiento libre');
      expect(find.text('workout-screen'), findsOneWidget);
    },
  );

  testWidgets('mientras carga muestra skeletons con la forma de la home', (
    tester,
  ) async {
    final harness = _Harness(loading: true);

    _configureView(tester);

    await tester.pumpWidget(harness.build());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.byKey(const Key('home_skeleton')), findsOneWidget);
    expect(find.byKey(const Key('week_line')), findsNothing);
    expect(find.text('Últimos 3 entrenos'), findsNothing);
  });

  testWidgets(
    'con disableAnimations el contenido aparece completo y sin bucles',
    (tester) async {
      final harness = _Harness(insights: _insights());

      _configureView(tester);
      await tester.pumpWidget(harness.build(disableAnimations: true));
      await tester.pump();
      await tester.pump();

      expect(find.text('Hola, César'), findsOneWidget);
      expect(find.text('3/4'), findsOneWidget);
      expect(find.text('Press banca +5 lb'), findsOneWidget);
      expect(find.byKey(const Key('recent_session_s1')), findsOneWidget);
      expect(find.byKey(const Key('week_line_trend')), findsOneWidget);
      expect(tester.hasRunningAnimations, isFalse);
    },
  );

  testWidgets('la home etiqueta repetir, detalle y la tendencia', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    try {
      final harness = _Harness(insights: _insights());

      await _pumpHome(tester, harness);

      expect(
        find.bySemanticsLabel(RegExp('Mejoras por semana')),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel(RegExp('Repetir Empuje')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Ver detalle')), findsOneWidget);

      final repeat = tester.getSize(find.byKey(const Key('recent_repeat_s1')));
      expect(repeat.width, greaterThanOrEqualTo(44));
      expect(repeat.height, greaterThanOrEqualTo(44));
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('un error muestra reintento y recupera los datos', (
    tester,
  ) async {
    final harness = _Harness(
      error: const NetworkError('No hay conexión a internet'),
      refreshed: _insights(),
    );

    await _pumpHome(tester, harness);

    expect(find.text('No pudimos cargar tu inicio'), findsOneWidget);
    expect(find.text('No hay conexión a internet'), findsOneWidget);
    expect(find.byKey(const Key('home_retry')), findsOneWidget);
    expect(find.byKey(const Key('week_line')), findsNothing);

    await tester.tap(find.byKey(const Key('home_retry')));
    await tester.pumpAndSettle();

    expect(harness.controller.refreshCount, 1);
    expect(find.text('Últimos 3 entrenos'), findsOneWidget);
    expect(find.text('No pudimos cargar tu inicio'), findsNothing);
  });

  testWidgets('con caché stale muestra la nota sin conexión', (tester) async {
    final harness = _Harness(
      insights: _insights(
        stale: true,
        loadedAt: DateTime.now().subtract(const Duration(minutes: 5)),
      ),
    );

    await _pumpHome(tester, harness);

    expect(find.byKey(const Key('home_stale_note')), findsOneWidget);
    expect(find.textContaining('Sin conexión · datos de hace'), findsOneWidget);
    expect(find.text('Últimos 3 entrenos'), findsOneWidget);
  });

  testWidgets('con sesión activa muestra Reanudar y oculta el siguiente', (
    tester,
  ) async {
    final harness = _Harness(insights: _insights());
    harness.sessions.session = _activeSession(title: 'Pierna');

    await _pumpHome(tester, harness);

    expect(find.byKey(const Key('home_resume')), findsOneWidget);
    expect(find.text('Reanudar'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('home_resume')),
        matching: find.text('Pierna'),
      ),
      findsOneWidget,
    );
    expect(find.textContaining('en curso'), findsOneWidget);
    expect(find.byKey(const Key('next_workout_card')), findsNothing);
    expect(find.byKey(const Key('app_nav_train_active')), findsOneWidget);

    await tester.tap(find.byKey(const Key('home_resume')));
    await tester.pumpAndSettle();

    expect(find.text('workout-screen'), findsOneWidget);
  });

  testWidgets('Reanudar avanza el tiempo cada segundo', (tester) async {
    final harness = _Harness(insights: _insights());
    harness.sessions.session = _activeSession(startedSecondsAgo: 5);
    var now = DateTime.now();
    harness.clock = () => now;

    await _pumpHome(tester, harness);

    String elapsedText() {
      return tester.widget<Text>(find.textContaining(' · en curso')).data!;
    }

    final before = elapsedText();
    now = now.add(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    final after = elapsedText();

    expect(after, isNot(before));
    expect(after, contains(' · en curso'));
  });

  testWidgets('con sesión activa y home cargando sigue mostrando Reanudar', (
    tester,
  ) async {
    final harness = _Harness(loading: true);
    harness.sessions.session = _activeSession(title: 'Pierna');

    _configureView(tester);
    await tester.pumpWidget(harness.build());
    for (var attempt = 0; attempt < 5; attempt++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    expect(find.byKey(const Key('home_resume')), findsOneWidget);
    expect(find.text('Reanudar'), findsOneWidget);
    expect(find.byKey(const Key('home_skeleton')), findsOneWidget);
    expect(find.text('Tu primer entrenamiento'), findsNothing);
    expect(find.byKey(const Key('home_empty_start')), findsNothing);
  });

  testWidgets('con sesión activa y error de home sigue mostrando Reanudar', (
    tester,
  ) async {
    final harness = _Harness(
      error: const NetworkError('No hay conexión a internet'),
    );
    harness.sessions.session = _activeSession(title: 'Pierna');

    await _pumpHome(tester, harness);

    expect(find.byKey(const Key('home_resume')), findsOneWidget);
    expect(find.text('Reanudar'), findsOneWidget);
    expect(find.text('No pudimos cargar tu inicio'), findsOneWidget);
    expect(find.byKey(const Key('home_retry')), findsOneWidget);
    expect(find.text('Tu primer entrenamiento'), findsNothing);
  });

  testWidgets('con sesión activa y sin entrenos no muestra el estado vacío', (
    tester,
  ) async {
    final harness = _Harness(insights: _insights(withSessions: false));
    harness.sessions.session = _activeSession(title: 'Pierna');

    await _pumpHome(tester, harness);

    expect(find.byKey(const Key('home_resume')), findsOneWidget);
    expect(find.byKey(const Key('week_line')), findsOneWidget);
    expect(find.text('Tu primer entrenamiento'), findsNothing);
    expect(find.byKey(const Key('home_empty_start')), findsNothing);
    expect(find.byKey(const Key('next_workout_card')), findsNothing);
  });

  testWidgets('Repetir inicia la plantilla de la sesión', (tester) async {
    final harness = _Harness(insights: _insights());

    await _pumpHome(tester, harness);

    await tester.tap(find.byKey(const Key('recent_repeat_s1')));
    await tester.pumpAndSettle();

    expect(harness.sessions.session?.routineId, 't1');
    expect(find.text('workout-screen'), findsOneWidget);
  });

  testWidgets('Empezar inicia la rutina siguiente', (tester) async {
    final harness = _Harness(insights: _insights());

    await _pumpHome(tester, harness);

    await tester.tap(find.byKey(const Key('next_start')));
    await tester.pumpAndSettle();

    expect(harness.sessions.session?.routineId, 't2');
    expect(find.text('workout-screen'), findsOneWidget);
  });

  testWidgets('las tarjetas, la nav y Ver todos abren sus destinos', (
    tester,
  ) async {
    final harness = _Harness(insights: _insights());

    await _pumpHome(tester, harness);

    await tester.tap(find.byKey(const Key('recent_session_s1')));
    await tester.pumpAndSettle();
    expect(find.text('history-detail-s1'), findsOneWidget);
    harness.router.pop();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ver todos'));
    await tester.pumpAndSettle();
    expect(find.text('progress-screen'), findsOneWidget);
    harness.router.go('/home');
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('app_nav_progress')));
    await tester.pumpAndSettle();
    expect(find.text('progress-screen'), findsOneWidget);
    harness.router.go('/home');
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('app_nav_routines')));
    await tester.pumpAndSettle();
    expect(find.text('templates-screen'), findsOneWidget);
    harness.router.go('/home');
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('app_nav_profile')));
    await tester.pumpAndSettle();
    expect(find.text('profile-screen'), findsOneWidget);
    harness.router.go('/home');
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('app_nav_train')));
    await tester.pumpAndSettle();
    expect(find.text('train-module-screen'), findsOneWidget);
    harness.router.pop();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('next_choose')));
    await tester.pumpAndSettle();
    expect(find.text('train-module-screen'), findsOneWidget);
  });

  testWidgets('el avatar admin muestra taller y usuarios, y cierra sesión', (
    tester,
  ) async {
    final harness = _Harness(insights: _insights(), admin: true);

    await _pumpHome(tester, harness);

    await tester.tap(find.byKey(const Key('app_avatar')));
    await tester.pumpAndSettle();

    expect(find.text('Mi perfil'), findsOneWidget);
    expect(find.text('Taller de ejercicios'), findsOneWidget);
    expect(find.text('Usuarios y roles'), findsOneWidget);
    expect(find.text('Cerrar sesión'), findsOneWidget);

    await tester.tap(find.byKey(const Key('app_avatar_profile')));
    await tester.pumpAndSettle();
    expect(find.text('profile-screen'), findsOneWidget);
    harness.router.go('/home');
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('app_avatar')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('app_avatar_workshop')));
    await tester.pumpAndSettle();
    expect(find.text('workshop-screen'), findsOneWidget);
    harness.router.pop();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('app_avatar')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('app_avatar_users')));
    await tester.pumpAndSettle();
    expect(find.text('users-screen'), findsOneWidget);
    harness.router.pop();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('app_avatar')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('app_avatar_signout')));
    await tester.pumpAndSettle();

    expect(harness.auth.currentUserId, isNull);
  });

  testWidgets('el avatar de un cliente no muestra las opciones admin', (
    tester,
  ) async {
    final harness = _Harness(insights: _insights());

    await _pumpHome(tester, harness);

    await tester.tap(find.byKey(const Key('app_avatar')));
    await tester.pumpAndSettle();

    expect(find.text('Mi perfil'), findsOneWidget);
    expect(find.text('Cerrar sesión'), findsOneWidget);
    expect(find.text('Taller de ejercicios'), findsNothing);
    expect(find.text('Usuarios y roles'), findsNothing);
  });

  testWidgets('pull to refresh refuerza home, plantillas y catálogo', (
    tester,
  ) async {
    final harness = _Harness(insights: _insights(), refreshed: _insights());

    await _pumpHome(tester, harness);

    expect(harness.templateBuilds.builds, 1);
    expect(harness.catalogBuilds.builds, 1);

    await tester.drag(find.byType(ListView), const Offset(0, 360));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(harness.controller.refreshCount, 1);
    expect(harness.templateBuilds.builds, 2);
    expect(harness.catalogBuilds.builds, 2);
  });

  testWidgets('WeekLine pinta 7 días, entrenados, hoy y semana completa', (
    tester,
  ) async {
    final insights = _insights(sessionsCount: 4);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: WeekLine(insights: insights, now: DateTime(2026, 11, 26, 10)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    for (var index = 0; index < 7; index++) {
      expect(find.byKey(Key('week_day_$index')), findsOneWidget);
    }
    expect(find.byKey(const Key('week_day_0_trained')), findsNothing);
    expect(find.byKey(const Key('week_day_1_trained')), findsOneWidget);
    expect(find.byKey(const Key('week_day_3_trained')), findsOneWidget);
    expect(find.byKey(const Key('week_day_5_trained')), findsOneWidget);
    expect(find.byKey(const Key('week_day_today')), findsOneWidget);
    expect(find.byKey(const Key('week_line_trend')), findsOneWidget);
    expect(find.text('4/4'), findsOneWidget);
    expect(find.text('Semana completa'), findsOneWidget);

    final untrainedDay = tester.widget<Text>(find.text('L'));
    expect(untrainedDay.style?.color, AppColors.textSecondary);
    expect(untrainedDay.style?.fontSize, 12);
  });

  testWidgets('WeekLine usa singular y cero en el conteo de mejoras', (
    tester,
  ) async {
    final now = DateTime.now();
    final oneImprovement = _improvements(now).first;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: WeekLine(
            insights: _insights(improvements: [oneImprovement]),
            now: DateTime(2026, 11, 26, 10),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('+1 mejora'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: WeekLine(
            insights: _insights(improvements: const []),
            now: DateTime(2026, 11, 26, 10),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Sin mejoras'), findsOneWidget);
  });

  testWidgets('RecentSessionCard descarta las mejoras muted', (tester) async {
    final session = RecentSession(
      id: 'muted-session',
      title: 'Empuje',
      startTime: DateTime(2026, 11, 29, 18),
      durationSeconds: 3000,
      setCount: 8,
      exerciseCount: 3,
      improvementsCount: 3,
      topImprovements: [
        HomeImprovement(
          exerciseId: 'bench',
          exerciseName: 'Press banca',
          setNumber: 1,
          previousWeightKg: 20,
          previousReps: 8,
          weightKg: 22.268,
          reps: 8,
          comparisonDate: DateTime(2026, 11, 22),
          sessionId: 'muted-session',
        ),
        HomeImprovement(
          exerciseId: 'row',
          exerciseName: 'Remo',
          setNumber: 2,
          previousWeightKg: 40,
          previousReps: 8,
          weightKg: 40,
          reps: 8,
          comparisonDate: DateTime(2026, 11, 22),
          sessionId: 'muted-session',
        ),
        HomeImprovement(
          exerciseId: 'squat',
          exerciseName: 'Sentadilla',
          setNumber: 3,
          previousWeightKg: 40,
          previousReps: 8,
          weightKg: 40,
          reps: 10,
          comparisonDate: DateTime(2026, 11, 22),
          sessionId: 'muted-session',
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: SingleChildScrollView(
            child: RecentSessionCard(
              session: session,
              unit: WeightUnit.lb,
              onOpen: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Press banca +5 lb'), findsOneWidget);
    expect(find.text('Sentadilla +2 reps'), findsOneWidget);
    expect(find.textContaining('Remo'), findsNothing);
    expect(find.text('+1 más'), findsOneWidget);
    expect(
      tester.widget<Text>(find.text('+1 más')).style?.color,
      AppColors.textSecondary,
    );
    final meta = tester.widget<Text>(
      find.text('50 min · 8 series · 3 ejercicios'),
    );
    expect(meta.style?.fontFeatures, isNotEmpty);
  });

  testWidgets('MiniTrend tolera listas vacías y de un solo punto', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const MiniTrend(points: []),
              MiniTrend(
                points: [
                  WeekPoint(
                    weekStart: DateTime(2026, 11, 23),
                    improvementsCount: 3,
                    isCurrent: true,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(MiniTrend), findsNWidgets(2));
  });

  testWidgets('la home en 800 usa la top bar y no duplica el header', (
    tester,
  ) async {
    final harness = _Harness(insights: _insights());

    await _pumpHome(tester, harness, width: 800, height: 1400);

    expect(find.byKey(const Key('app_top_tab_home')), findsOneWidget);
    expect(find.byKey(const Key('app_top_train')), findsOneWidget);
    expect(find.byKey(const Key('app_nav_home')), findsNothing);
    expect(find.byKey(const Key('app_rail_home')), findsNothing);
    expect(find.text('CR'), findsOneWidget);
    expect(find.byKey(const Key('app_avatar')), findsOneWidget);
    expect(
      tester.getSize(find.byKey(const Key('app_shell_content'))).width,
      760,
    );
  });

  testWidgets('la home en 1200 usa el rail y no duplica el header', (
    tester,
  ) async {
    final harness = _Harness(insights: _insights());

    await _pumpHome(tester, harness, width: 1200, height: 1400);

    expect(find.byKey(const Key('app_rail_home')), findsOneWidget);
    expect(find.byKey(const Key('app_rail_train')), findsOneWidget);
    expect(find.byKey(const Key('app_top_tab_home')), findsNothing);
    expect(find.byKey(const Key('app_nav_home')), findsNothing);
    expect(find.text('CR'), findsOneWidget);
    expect(find.byKey(const Key('app_avatar')), findsOneWidget);
    expect(
      tester.getSize(find.byKey(const Key('app_shell_content'))).width,
      1100,
    );
  });

  for (final width in [320.0, 360.0]) {
    testWidgets(
      'la home no recorta la semana ni la sección a ${width.toInt()} px y 1.3x',
      (tester) async {
        final harness = _Harness(insights: _insights());

        await _pumpHome(
          tester,
          harness,
          width: width,
          height: 1800,
          textScale: 1.3,
        );

        expect(tester.takeException(), isNull);

        final count = tester.renderObject<RenderParagraph>(find.text('3/4'));
        expect(count.didExceedMaxLines, isFalse);

        final title = tester.renderObject<RenderParagraph>(
          find.text('Últimos 3 entrenos'),
        );
        expect(title.didExceedMaxLines, isFalse);

        final improvements = tester.renderObject<RenderParagraph>(
          find.text('+2 mejoras'),
        );
        expect(improvements.didExceedMaxLines, isFalse);
        expect(find.byKey(const Key('week_line_trend')), findsOneWidget);
      },
    );
  }
}

Future<void> _pumpHome(
  WidgetTester tester,
  _Harness harness, {
  double width = 440,
  double height = 1400,
  double textScale = 1.0,
}) async {
  _configureView(tester, width: width, height: height, textScale: textScale);

  await tester.pumpWidget(harness.build());
  await tester.pumpAndSettle();
}

void _configureView(
  WidgetTester tester, {
  double width = 440,
  double height = 1400,
  double textScale = 1.0,
}) {
  tester.view.physicalSize = Size(width * 3, height * 3);
  tester.view.devicePixelRatio = 3;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

Future<void> _loadAppFonts() async {
  final archivo = FontLoader('Archivo')
    ..addFont(rootBundle.load('assets/fonts/archivo/Archivo-Variable.ttf'));
  final inter = FontLoader('Inter')
    ..addFont(rootBundle.load('assets/fonts/inter/Inter-Variable.ttf'));
  await Future.wait([archivo.load(), inter.load()]);
}

const UserProfile _clientProfile = UserProfile(
  id: 'user-1',
  email: 'cesar@example.com',
  displayName: 'César',
  role: UserRole.client,
  preferredUnit: WeightUnit.lb,
  isActive: true,
  weeklyGoal: 4,
);

const UserProfile _adminProfile = UserProfile(
  id: 'user-1',
  email: 'cesar@example.com',
  displayName: 'César',
  role: UserRole.admin,
  preferredUnit: WeightUnit.lb,
  isActive: true,
  weeklyGoal: 4,
);

class _Harness {
  _Harness({
    HomeInsights? insights,
    HomeInsights? refreshed,
    bool loading = false,
    Object? error,
    bool admin = false,
    List<RoutineTemplate>? templates,
  }) : auth = FakeAuthRepository(
         profile: admin ? _adminProfile : _clientProfile,
         initialUserId: 'user-1',
       ),
       sessions = FakeActiveSessionRepository(),
       routines = FakeRoutineRepository(
         templates:
             templates ?? [_template('t1', 'Empuje'), _template('t2', 'Tirón')],
       ) {
    controller = _FakeHomeInsightsController(
      initial: insights,
      refreshed: refreshed,
      loading: loading,
      initialError: error,
    );
    router = GoRouter(
      initialLocation: '/home',
      routes: [
        GoRoute(
          path: '/home',
          builder: (_, _) => Stack(
            fit: StackFit.expand,
            children: [
              const HomePage(),
              Consumer(
                builder: (context, ref, _) {
                  ref.watch(templateListProvider);
                  ref.watch(catalogProvider);
                  return const SizedBox.shrink();
                },
              ),
            ],
          ),
        ),
        GoRoute(
          path: '/progress',
          builder: (_, _) => const Scaffold(body: Text('progress-screen')),
        ),
        GoRoute(
          path: '/progress/exercises/:id',
          builder: (_, _) =>
              const Scaffold(body: Text('progress-exercise-screen')),
        ),
        GoRoute(
          path: '/history',
          builder: (_, _) => const Scaffold(body: Text('history-screen')),
        ),
        GoRoute(
          path: '/history/:id',
          builder: (_, state) => Scaffold(
            body: Text('history-detail-${state.pathParameters['id']}'),
          ),
        ),
        GoRoute(
          path: '/templates',
          builder: (_, _) => const Scaffold(body: Text('templates-screen')),
        ),
        GoRoute(
          path: '/templates/new',
          builder: (_, _) => const Scaffold(body: Text('template-new')),
        ),
        GoRoute(
          path: '/profile',
          builder: (_, _) => const Scaffold(body: Text('profile-screen')),
        ),
        GoRoute(
          path: '/workout/start',
          builder: (_, _) => const Scaffold(body: Text('train-module-screen')),
        ),
        GoRoute(
          path: '/workout',
          builder: (_, _) => const Scaffold(body: Text('workout-screen')),
        ),
        GoRoute(
          path: '/admin/exercises',
          builder: (_, _) => const Scaffold(body: Text('workshop-screen')),
        ),
        GoRoute(
          path: '/admin/users',
          builder: (_, _) => const Scaffold(body: Text('users-screen')),
        ),
      ],
    );
    addTearDown(router.dispose);
    addTearDown(auth.dispose);
  }

  final FakeAuthRepository auth;
  final FakeActiveSessionRepository sessions;
  final FakeRoutineRepository routines;
  final FakeNotificationScheduler notifications = FakeNotificationScheduler();
  final _BuildCounter templateBuilds = _BuildCounter();
  final _BuildCounter catalogBuilds = _BuildCounter();
  DateTime Function() clock = () => DateTime.now();
  late final _FakeHomeInsightsController controller;
  late final GoRouter router;

  Widget build({bool disableAnimations = false}) {
    return ProviderScope(
      retry: (_, _) => null,
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        activeSessionRepositoryProvider.overrideWithValue(sessions),
        notificationSchedulerProvider.overrideWithValue(notifications),
        routineRepositoryProvider.overrideWithValue(routines),
        homeInsightsControllerProvider.overrideWith(() => controller),
        homeClockProvider.overrideWithValue(() => clock()),
        templateListProvider.overrideWith(
          () => _FakeTemplateListController(templateBuilds),
        ),
        catalogProvider.overrideWith(
          () => _FakeCatalogController(catalogBuilds),
        ),
      ],
      child: MaterialApp.router(
        theme: AppTheme.dark,
        routerConfig: router,
        builder: disableAnimations
            ? (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(disableAnimations: true),
                child: child!,
              )
            : null,
      ),
    );
  }
}

class _BuildCounter {
  int builds = 0;
}

class _FakeTemplateListController extends TemplateListController {
  _FakeTemplateListController(this.counter);

  final _BuildCounter counter;

  @override
  Future<List<RoutineTemplateSummary>> build() async {
    counter.builds++;
    return const [];
  }
}

class _FakeCatalogController extends CatalogController {
  _FakeCatalogController(this.counter);

  final _BuildCounter counter;

  @override
  Future<CatalogData> build() async {
    counter.builds++;
    return const CatalogData(exercises: [], fromCache: false);
  }
}

class _FakeHomeInsightsController extends HomeInsightsController {
  _FakeHomeInsightsController({
    this.initial,
    this.refreshed,
    this.loading = false,
    this.initialError,
  });

  final HomeInsights? initial;
  final HomeInsights? refreshed;
  final bool loading;
  final Object? initialError;
  final Completer<HomeInsights> _never = Completer<HomeInsights>();
  int refreshCount = 0;

  @override
  Future<HomeInsights> build() {
    if (loading) {
      return _never.future;
    }
    final error = initialError;
    if (error != null) {
      return Future<HomeInsights>.error(error);
    }
    return Future<HomeInsights>.value(initial!);
  }

  @override
  Future<void> refresh() async {
    refreshCount++;
    final next = refreshed;
    if (next != null) {
      state = AsyncData(next);
    }
  }
}

HomeInsights _insights({
  bool stale = false,
  bool withSessions = true,
  bool withNext = true,
  int sessionsCount = 3,
  List<HomeImprovement>? improvements,
  DateTime? loadedAt,
}) {
  final now = DateTime.now();
  final weeklyImprovements = improvements ?? _improvements(now);

  return HomeInsights(
    weekStart: DateTime(2026, 11, 23),
    weekEnd: DateTime(2026, 11, 29, 23, 59),
    weeklyGoal: 4,
    sessionsCount: withSessions ? sessionsCount : 0,
    trainedDays: withSessions
        ? [
            DateTime(2026, 11, 24),
            DateTime(2026, 11, 26),
            DateTime(2026, 11, 28),
          ]
        : const [],
    nextRoutine: withNext
        ? NextRoutine(
            id: 't2',
            title: 'Tirón',
            exerciseCount: 4,
            lastTrainedAt: DateTime(2026, 11, 20),
            avgDurationSeconds: 3000,
          )
        : null,
    recentSessions: withSessions
        ? [
            RecentSession(
              id: 's1',
              title: 'Empuje',
              routineId: 't1',
              startTime: _daysAgo(now, 0),
              durationSeconds: 3200,
              setCount: 9,
              exerciseCount: 3,
              improvementsCount: 3,
              topImprovements: weeklyImprovements.take(2).toList(),
            ),
            RecentSession(
              id: 's2',
              title: 'Pierna',
              routineId: 't2',
              startTime: _daysAgo(now, 1),
              durationSeconds: 2700,
              setCount: 8,
              exerciseCount: 3,
              improvementsCount: 0,
              topImprovements: const [],
            ),
            RecentSession(
              id: 's3',
              title: 'Entrenamiento libre',
              startTime: _daysAgo(now, 4),
              durationSeconds: 1800,
              setCount: 6,
              exerciseCount: 2,
              improvementsCount: 0,
              topImprovements: const [],
            ),
          ]
        : const [],
    improvements: withSessions ? weeklyImprovements : const [],
    prCount: withSessions ? 1 : 0,
    weeklySeries: [
      WeekPoint(
        weekStart: DateTime(2026, 10, 19),
        improvementsCount: 2,
        isCurrent: false,
      ),
      WeekPoint(
        weekStart: DateTime(2026, 10, 26),
        improvementsCount: 4,
        isCurrent: false,
      ),
      WeekPoint(
        weekStart: DateTime(2026, 11, 2),
        improvementsCount: 1,
        isCurrent: false,
      ),
      WeekPoint(
        weekStart: DateTime(2026, 11, 9),
        improvementsCount: 5,
        isCurrent: false,
      ),
      WeekPoint(
        weekStart: DateTime(2026, 11, 16),
        improvementsCount: 3,
        isCurrent: false,
      ),
      WeekPoint(
        weekStart: DateTime(2026, 11, 23),
        improvementsCount: 2,
        isCurrent: true,
      ),
    ],
    loadedAt: loadedAt ?? now,
    isStale: stale,
  );
}

List<HomeImprovement> _improvements(DateTime now) {
  return [
    HomeImprovement(
      exerciseId: 'bench',
      exerciseName: 'Press banca',
      setNumber: 1,
      previousWeightKg: 20,
      previousReps: 8,
      weightKg: 22.268,
      reps: 8,
      comparisonDate: now.subtract(const Duration(days: 7)),
      sessionId: 's0',
    ),
    HomeImprovement(
      exerciseId: 'squat',
      exerciseName: 'Sentadilla',
      setNumber: 2,
      previousWeightKg: 40,
      previousReps: 8,
      weightKg: 40,
      reps: 10,
      comparisonDate: now.subtract(const Duration(days: 7)),
      sessionId: 's0',
    ),
  ];
}

DateTime _daysAgo(DateTime now, int days) {
  return DateTime(now.year, now.month, now.day - days, 18);
}

RoutineTemplate _template(String id, String title) {
  return RoutineTemplate(
    id: id,
    title: title,
    updatedAt: DateTime(2026, 11, 28),
    exercises: const [
      RoutineExercise(
        exerciseId: 'ex-1',
        exerciseName: 'Press de banca',
        sortOrder: 1,
        sets: [],
      ),
    ],
  );
}

ActiveSession _activeSession({
  String title = 'Entrenamiento',
  int startedSecondsAgo = 720,
}) {
  return ActiveSession(
    clientSessionId: 'active-1',
    title: title,
    userId: 'user-1',
    startedAtMs: DateTime.now()
        .subtract(Duration(seconds: startedSecondsAgo))
        .millisecondsSinceEpoch,
    exercises: const [],
  );
}
