import 'package:cr_pro/app/theme.dart';
import 'package:cr_pro/features/auth/domain/weight_unit.dart';
import 'package:cr_pro/features/workout/data/workout_providers.dart';
import 'package:cr_pro/features/workout/domain/workout_models.dart';
import 'package:cr_pro/features/workout/presentation/widgets/rest_timer_bar.dart';
import 'package:cr_pro/features/workout/presentation/widgets/workout_exercise_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_ghost_repository.dart';

void main() {
  setUpAll(() async {
    await _loadFont('Archivo', 'assets/fonts/archivo/Archivo-Variable.ttf');
    await _loadFont('Inter', 'assets/fonts/inter/Inter-Variable.ttf');
  });

  testWidgets('en ancho muestra cabecera de columnas y todas las filas', (
    tester,
  ) async {
    await _pump(
      tester,
      width: 800,
      exercise: _exercise(
        sets: const [
          ActiveSet(
            setNumber: 1,
            clientSetId: 's1',
            weightKg: 60,
            reps: 10,
            completed: true,
          ),
          ActiveSet(setNumber: 2, clientSetId: 's2', weightKg: 60, reps: 8),
        ],
      ),
    );

    expect(find.text('ANTERIOR'), findsOneWidget);
    expect(find.text('PESO (kg)'), findsOneWidget);
    expect(find.byKey(const Key('workout_reps_e1_1')), findsOneWidget);
    expect(find.byKey(const Key('workout_reps_e1_2')), findsOneWidget);
  });

  testWidgets('en compacto usa cabecera única y filas densas', (tester) async {
    await _pump(
      tester,
      width: 390,
      exercise: _exercise(
        sets: const [
          ActiveSet(setNumber: 1, clientSetId: 's1', weightKg: 60, reps: 10),
          ActiveSet(setNumber: 2, clientSetId: 's2', weightKg: 60, reps: 8),
        ],
      ),
    );

    expect(find.text('SERIE'), findsOneWidget);
    expect(find.text('ANTERIOR'), findsOneWidget);
    expect(find.text('PESO (kg)'), findsOneWidget);
    expect(find.text('Peso'), findsNothing);
    expect(
      tester.getSize(find.byKey(const Key('workout_set_e1_1'))).height,
      lessThanOrEqualTo(56),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a 320 dp con texto 1.3x no desborda', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await _pump(
      tester,
      width: 320,
      exercise: _exercise(
        sets: const [
          ActiveSet(
            setNumber: 1,
            clientSetId: 's1',
            weightKg: 100,
            reps: 12,
            rir: 2,
          ),
          ActiveSet(
            setNumber: 2,
            clientSetId: 's2',
            weightKg: 100,
            reps: 12,
            completed: true,
          ),
        ],
      ),
    );

    expect(tester.takeException(), isNull);
  });

  testWidgets('muestra la barra de descanso bajo la tabla y la conecta', (
    tester,
  ) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final harness = await _pump(
      tester,
      width: 390,
      nowMs: now,
      activeRestSetNumber: 1,
      exercise: _exercise(
        sets: [
          ActiveSet(
            setNumber: 1,
            clientSetId: 's1',
            weightKg: 60,
            reps: 10,
            completed: true,
            completedAtMs: now,
            restEndsAtMs: now + 60000,
          ),
        ],
      ),
    );

    expect(find.byType(RestTimerBar), findsOneWidget);

    await tester.tap(find.byKey(const Key('workout_rest_plus_e1_1')));
    expect(harness.currentState!.adjusted, [(setNumber: 1, delta: 30)]);
  });

  testWidgets('swipe a la izquierda elimina sin confirmación', (tester) async {
    final harness = await _pump(
      tester,
      width: 390,
      exercise: _exercise(
        sets: const [
          ActiveSet(setNumber: 1, clientSetId: 's1', weightKg: 60, reps: 10),
          ActiveSet(setNumber: 2, clientSetId: 's2', weightKg: 60, reps: 8),
        ],
      ),
    );

    await tester.drag(
      find.byKey(const Key('workout_set_label_e1_1')),
      const Offset(-500, 0),
    );
    await tester.pumpAndSettle();

    expect(harness.currentState!.deleted, ['s1']);
  });

  testWidgets('el swipe también funciona en la tabla ancha', (tester) async {
    final harness = await _pump(
      tester,
      width: 800,
      exercise: _exercise(
        sets: const [
          ActiveSet(setNumber: 1, clientSetId: 's1', weightKg: 60, reps: 10),
          ActiveSet(setNumber: 2, clientSetId: 's2', weightKg: 60, reps: 8),
        ],
      ),
    );

    await tester.drag(
      find.byKey(const Key('workout_set_label_e1_1')),
      const Offset(-500, 0),
    );
    await tester.pumpAndSettle();

    expect(harness.currentState!.deleted, ['s1']);
  });

  testWidgets('long-press abre Eliminar y borra sin confirmación', (
    tester,
  ) async {
    final harness = await _pump(
      tester,
      width: 390,
      exercise: _exercise(
        sets: const [
          ActiveSet(setNumber: 1, clientSetId: 's1', weightKg: 60, reps: 10),
          ActiveSet(setNumber: 2, clientSetId: 's2', weightKg: 60, reps: 8),
        ],
      ),
    );

    await tester.longPress(find.byKey(const Key('workout_set_label_e1_1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Eliminar'));
    await tester.pumpAndSettle();

    expect(harness.currentState!.deleted, ['s1']);
  });

  testWidgets('el último set no se puede borrar y avisa', (tester) async {
    final harness = await _pump(
      tester,
      width: 390,
      exercise: _exercise(
        sets: const [
          ActiveSet(setNumber: 1, clientSetId: 's1', weightKg: 60, reps: 10),
        ],
      ),
    );

    await tester.drag(
      find.byKey(const Key('workout_set_label_e1_1')),
      const Offset(-500, 0),
    );
    await tester.pumpAndSettle();

    expect(harness.currentState!.deleted, isEmpty);
    expect(find.text('Debe quedar al menos una serie'), findsOneWidget);
  });

  testWidgets('long-press en el último set avisa y no abre el menú', (
    tester,
  ) async {
    final harness = await _pump(
      tester,
      width: 390,
      exercise: _exercise(
        sets: const [
          ActiveSet(setNumber: 1, clientSetId: 's1', weightKg: 60, reps: 10),
        ],
      ),
    );

    await tester.longPress(find.byKey(const Key('workout_set_label_e1_1')));
    await tester.pumpAndSettle();

    expect(find.text('Eliminar'), findsNothing);
    expect(find.text('Debe quedar al menos una serie'), findsOneWidget);
    expect(harness.currentState!.deleted, isEmpty);
  });

  testWidgets('dos swipes seguidos borran las series correctas', (
    tester,
  ) async {
    final harness = await _pump(
      tester,
      width: 390,
      renumberOnDelete: true,
      exercise: _exercise(
        sets: const [
          ActiveSet(setNumber: 1, clientSetId: 's1', weightKg: 60, reps: 10),
          ActiveSet(setNumber: 2, clientSetId: 's2', weightKg: 65, reps: 8),
          ActiveSet(setNumber: 3, clientSetId: 's3', weightKg: 70, reps: 6),
        ],
      ),
    );

    await tester.drag(
      find.byKey(const Key('workout_set_label_e1_1')),
      const Offset(-500, 0),
    );
    await tester.drag(
      find.byKey(const Key('workout_set_label_e1_2')),
      const Offset(-500, 0),
    );
    await tester.pumpAndSettle();

    expect(harness.currentState!.deleted, ['s1', 's2']);
    expect(tester.takeException(), isNull);
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('workout_weight_e1_1')))
          .controller!
          .text,
      '70',
    );
  });

  testWidgets('agregar serie llama onAddSet', (tester) async {
    final harness = await _pump(
      tester,
      width: 390,
      exercise: _exercise(
        sets: const [
          ActiveSet(setNumber: 1, clientSetId: 's1', weightKg: 60, reps: 10),
        ],
      ),
    );

    await tester.tap(find.byKey(const Key('workout_add_set_e1')));
    expect(harness.currentState!.adds, 1);
  });

  testWidgets('tras borrar, las filas restantes conservan sus valores', (
    tester,
  ) async {
    final harness = await _pump(
      tester,
      width: 390,
      renumberOnDelete: true,
      exercise: _exercise(
        sets: const [
          ActiveSet(setNumber: 1, clientSetId: 's1', weightKg: 60, reps: 10),
          ActiveSet(setNumber: 2, clientSetId: 's2', weightKg: 65, reps: 8),
          ActiveSet(setNumber: 3, clientSetId: 's3', weightKg: 70, reps: 6),
        ],
      ),
    );

    await tester.drag(
      find.byKey(const Key('workout_set_label_e1_1')),
      const Offset(-500, 0),
    );
    await tester.pumpAndSettle();

    expect(harness.currentState!.deleted, ['s1']);
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('workout_weight_e1_1')))
          .controller!
          .text,
      '65',
    );
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('workout_weight_e1_2')))
          .controller!
          .text,
      '70',
    );
  });

  testWidgets('long-press en el nombre pide reordenar', (tester) async {
    var calls = 0;
    await _pump(
      tester,
      width: 390,
      onNameLongPress: () => calls++,
      exercise: _exercise(
        sets: const [ActiveSet(setNumber: 1, clientSetId: 's1', reps: 8)],
      ),
    );

    await tester.longPress(find.text('Press de banca'));
    await tester.pump();

    expect(calls, 1);
  });

  testWidgets('el menú ofrece reemplazar, ordenar y eliminar', (tester) async {
    var replaced = 0;
    var deleted = 0;
    var reordered = 0;
    await _pump(
      tester,
      width: 390,
      onReplaceExercise: () => replaced++,
      onDeleteExercise: () => deleted++,
      onReorder: () => reordered++,
      exercise: _exercise(
        sets: const [ActiveSet(setNumber: 1, clientSetId: 's1', reps: 8)],
      ),
    );

    Future<void> openMenu() async {
      await tester.tap(find.byKey(const Key('workout_exercise_menu_e1')));
      await tester.pumpAndSettle();
    }

    await openMenu();
    expect(find.text('Reemplazar'), findsOneWidget);
    await tester.tap(find.byKey(const Key('workout_exercise_replace_e1')));
    await tester.pumpAndSettle();

    await openMenu();
    expect(find.text('Ordenar'), findsOneWidget);
    await tester.tap(find.byKey(const Key('workout_exercise_reorder_e1')));
    await tester.pumpAndSettle();

    await openMenu();
    expect(find.text('Eliminar'), findsOneWidget);
    await tester.tap(find.byKey(const Key('workout_exercise_delete_e1')));
    await tester.pumpAndSettle();

    expect(replaced, 1);
    expect(reordered, 1);
    expect(deleted, 1);
  });

  testWidgets('pasa el dato fantasma con RIR exponente', (tester) async {
    await _pump(
      tester,
      width: 800,
      exercise: _exercise(
        sets: const [
          ActiveSet(setNumber: 1, clientSetId: 's1', weightKg: 40, reps: 8),
        ],
      ),
      ghosts: const [GhostSet(setNumber: 1, weightKg: 40, reps: 12, rir: 9)],
    );

    expect(find.text('40 kg × 12⁹'), findsOneWidget);
  });

  testWidgets('la cabecera y los campos cambian de unidad', (tester) async {
    final harness = await _pump(
      tester,
      width: 800,
      exercise: _exercise(
        sets: const [
          ActiveSet(setNumber: 1, clientSetId: 's1', weightKg: 40, reps: 8),
        ],
      ),
    );

    harness.currentState!.updateUnit(WeightUnit.lb);
    await tester.pump();

    expect(find.text('PESO (lb)'), findsOneWidget);
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('workout_weight_e1_1')))
          .controller!
          .text,
      '88.2',
    );
  });
}

ActiveExercise _exercise({required List<ActiveSet> sets, String id = 'e1'}) {
  return ActiveExercise(
    exerciseId: id,
    name: 'Press de banca',
    sortOrder: 1,
    sets: sets,
  );
}

Future<GlobalKey<_CardHarnessState>> _pump(
  WidgetTester tester, {
  required ActiveExercise exercise,
  required double width,
  int? activeRestSetNumber,
  int? nowMs,
  bool renumberOnDelete = false,
  VoidCallback? onNameLongPress,
  VoidCallback? onReplaceExercise,
  VoidCallback? onDeleteExercise,
  VoidCallback? onReorder,
  List<GhostSet> ghosts = const [],
  FakeGhostRepository? ghostRepository,
}) async {
  tester.view.physicalSize = Size(width, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final key = GlobalKey<_CardHarnessState>();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ghostRepositoryProvider.overrideWithValue(
          ghostRepository ?? FakeGhostRepository(ghosts: ghosts),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: _CardHarness(
              key: key,
              initialExercise: exercise,
              initialUnit: WeightUnit.kg,
              activeRestSetNumber: activeRestSetNumber,
              nowMs: nowMs ?? DateTime.now().millisecondsSinceEpoch,
              renumberOnDelete: renumberOnDelete,
              onNameLongPress: onNameLongPress,
              onReplaceExercise: onReplaceExercise,
              onDeleteExercise: onDeleteExercise,
              onReorder: onReorder,
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return key;
}

class _CardHarness extends StatefulWidget {
  const _CardHarness({
    super.key,
    required this.initialExercise,
    required this.initialUnit,
    required this.activeRestSetNumber,
    required this.nowMs,
    required this.renumberOnDelete,
    required this.onNameLongPress,
    required this.onReplaceExercise,
    required this.onDeleteExercise,
    required this.onReorder,
  });

  final ActiveExercise initialExercise;
  final WeightUnit initialUnit;
  final int? activeRestSetNumber;
  final int nowMs;
  final bool renumberOnDelete;
  final VoidCallback? onNameLongPress;
  final VoidCallback? onReplaceExercise;
  final VoidCallback? onDeleteExercise;
  final VoidCallback? onReorder;

  @override
  State<_CardHarness> createState() => _CardHarnessState();
}

class _CardHarnessState extends State<_CardHarness> {
  late ActiveExercise _exercise = widget.initialExercise;
  late WeightUnit _unit = widget.initialUnit;
  late final ValueNotifier<int> _nowMs = ValueNotifier<int>(widget.nowMs);

  @override
  void didUpdateWidget(covariant _CardHarness oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.nowMs != widget.nowMs) {
      _nowMs.value = widget.nowMs;
    }
  }

  @override
  void dispose() {
    _nowMs.dispose();
    super.dispose();
  }

  final List<String> deleted = [];
  final List<({int setNumber, int delta})> adjusted = [];
  final List<int> skipped = [];
  int adds = 0;

  void updateUnit(WeightUnit unit) {
    setState(() => _unit = unit);
  }

  Future<bool> _delete(String clientSetId) async {
    deleted.add(clientSetId);
    final remaining = _exercise.sets
        .where((set) => set.clientSetId != clientSetId)
        .toList();
    if (remaining.isEmpty || remaining.length == _exercise.sets.length) {
      return false;
    }

    setState(() {
      _exercise = _exercise.copyWith(
        sets: widget.renumberOnDelete
            ? [
                for (var index = 0; index < remaining.length; index++)
                  remaining[index].copyWith(setNumber: index + 1),
              ]
            : remaining,
      );
    });
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return WorkoutExerciseCard(
      exercise: _exercise,
      unit: _unit,
      nowMs: _nowMs,
      activeRestSetNumber: widget.activeRestSetNumber,
      onNameLongPress: widget.onNameLongPress,
      onReplaceExercise: widget.onReplaceExercise,
      onDeleteExercise: widget.onDeleteExercise,
      onReorder: widget.onReorder,
      onUpdate: (set) => setState(() {
        _exercise = _exercise.copyWith(
          sets: [
            for (final current in _exercise.sets)
              current.setNumber == set.setNumber ? set : current,
          ],
        );
      }),
      onToggle: (setNumber, completed) => setState(() {
        _exercise = _exercise.copyWith(
          sets: [
            for (final current in _exercise.sets)
              current.setNumber == setNumber
                  ? current.copyWith(completed: completed)
                  : current,
          ],
        );
      }),
      onAddSet: () => adds++,
      onDeleteSet: _delete,
      onAdjustRest: (setNumber, delta) =>
          adjusted.add((setNumber: setNumber, delta: delta)),
      onSkipRest: skipped.add,
    );
  }
}

Future<void> _loadFont(String family, String asset) async {
  final loader = FontLoader(family)..addFont(rootBundle.load(asset));
  await loader.load();
}
