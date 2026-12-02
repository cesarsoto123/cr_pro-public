import 'package:cr_pro/app/theme.dart';
import 'package:cr_pro/features/auth/domain/weight_unit.dart';
import 'package:cr_pro/features/workout/domain/workout_models.dart';
import 'package:cr_pro/features/workout/presentation/widgets/workout_set_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUpAll(() async {
    await _loadFont('Archivo', 'assets/fonts/archivo/Archivo-Variable.ttf');
    await _loadFont('Inter', 'assets/fonts/inter/Inter-Variable.ttf');
  });

  testWidgets('siempre muestra peso, reps, RIR y check', (tester) async {
    await _pump(
      tester,
      set: const ActiveSet(
        setNumber: 1,
        clientSetId: 's1',
        weightKg: 40,
        reps: 8,
      ),
    );

    expect(find.byKey(const Key('workout_weight_e1_1')), findsOneWidget);
    expect(find.byKey(const Key('workout_reps_e1_1')), findsOneWidget);
    expect(find.byKey(const Key('workout_rir_e1_1')), findsOneWidget);
    expect(find.byKey(const Key('workout_done_e1_1')), findsOneWidget);
  });

  testWidgets('el anterior usa RIR como exponente', (tester) async {
    await _pump(
      tester,
      set: const ActiveSet(setNumber: 1, weightKg: 40, reps: 8),
      ghost: const GhostSet(setNumber: 1, weightKg: 40, reps: 12, rir: 9),
    );

    expect(find.text('40 kg × 12⁹'), findsOneWidget);
  });

  testWidgets('sin RIR no hay exponente y sin fantasma muestra —', (
    tester,
  ) async {
    await _pump(
      tester,
      set: const ActiveSet(setNumber: 1, weightKg: 40, reps: 8),
      ghost: const GhostSet(setNumber: 1, weightKg: 40, reps: 12),
    );
    expect(find.text('40 kg × 12'), findsOneWidget);

    await _pump(
      tester,
      set: const ActiveSet(setNumber: 1, weightKg: 40, reps: 8),
    );
    expect(find.text('—'), findsOneWidget);
  });

  testWidgets('muestra cargando y error del dato anterior', (tester) async {
    await _pump(
      tester,
      set: const ActiveSet(setNumber: 1, weightKg: 40, reps: 8),
      ghostStatus: GhostLoadStatus.loading,
    );
    expect(find.text('…'), findsOneWidget);

    await _pump(
      tester,
      set: const ActiveSet(setNumber: 1, weightKg: 40, reps: 8),
      ghostStatus: GhostLoadStatus.error,
    );
    expect(find.text('—'), findsOneWidget);
  });

  testWidgets('compacto usa una sola fila densa', (tester) async {
    await _pump(
      tester,
      compact: true,
      set: const ActiveSet(
        setNumber: 1,
        clientSetId: 's1',
        weightKg: 40,
        reps: 8,
        rir: 2,
      ),
    );

    expect(find.byKey(const Key('workout_set_label_e1_1')), findsOneWidget);
    expect(find.byKey(const Key('workout_weight_e1_1')), findsOneWidget);
    expect(find.byKey(const Key('workout_reps_e1_1')), findsOneWidget);
    expect(find.byKey(const Key('workout_rir_e1_1')), findsOneWidget);
    expect(find.byKey(const Key('workout_done_e1_1')), findsOneWidget);
    expect(
      tester.getSize(find.byKey(const Key('workout_set_e1_1'))).height,
      lessThanOrEqualTo(56),
    );
  });

  testWidgets('compacto a 320 dp con texto 1.3x no desborda', (tester) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await _pump(
      tester,
      compact: true,
      set: const ActiveSet(setNumber: 1, weightKg: 100, reps: 12, rir: 2),
    );

    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('workout_set_label_e1_1')), findsOneWidget);
    expect(find.byKey(const Key('workout_weight_e1_1')), findsOneWidget);
    expect(
      tester.getSize(find.byKey(const Key('workout_set_e1_1'))).height,
      lessThanOrEqualTo(56),
    );
  });

  testWidgets('compacto muestra el anterior compacto con exponente', (
    tester,
  ) async {
    await _pump(
      tester,
      compact: true,
      set: const ActiveSet(setNumber: 1, weightKg: 40, reps: 8),
      ghost: const GhostSet(setNumber: 1, weightKg: 40, reps: 12, rir: 9),
    );

    expect(find.text('40kg×12⁹'), findsOneWidget);
  });

  testWidgets('el check se deshabilita con reps vacías y avisa al completar', (
    tester,
  ) async {
    final toggles = <bool>[];
    await _pump(
      tester,
      set: const ActiveSet(setNumber: 1, weightKg: 40),
      onToggle: toggles.add,
    );

    final check = find.byKey(const Key('workout_done_e1_1'));
    expect(tester.widget<IconButton>(check).onPressed, isNull);

    await tester.enterText(find.byKey(const Key('workout_reps_e1_1')), '8');
    await tester.pump();

    expect(tester.widget<IconButton>(check).onPressed, isNotNull);
    await tester.tap(check);
    await tester.pump();

    expect(toggles, [true]);
  });

  testWidgets('una serie completada sigue editable y se puede desmarcar', (
    tester,
  ) async {
    final toggles = <bool>[];
    await _pump(
      tester,
      set: const ActiveSet(
        setNumber: 1,
        weightKg: 40,
        reps: 8,
        completed: true,
      ),
      onToggle: toggles.add,
    );

    expect(find.byKey(const Key('workout_weight_e1_1')), findsOneWidget);
    expect(find.byKey(const Key('workout_reps_e1_1')), findsOneWidget);

    await tester.tap(find.byKey(const Key('workout_done_e1_1')));
    await tester.pump();

    expect(toggles, [false]);
  });

  testWidgets('cambiar de unidad actualiza el peso y conserva el cursor', (
    tester,
  ) async {
    final harness = await _pump(
      tester,
      set: const ActiveSet(setNumber: 1, weightKg: 40, reps: 8, rir: 2),
    );

    final reps = find.byKey(const Key('workout_reps_e1_1'));
    await tester.tap(reps);
    await tester.enterText(reps, '10.');
    await tester.pump();
    final cursor = tester
        .widget<TextField>(reps)
        .controller!
        .selection
        .baseOffset;

    harness.currentState!.updateUnit(WeightUnit.lb);
    await tester.pump();

    expect(
      tester
          .widget<TextField>(find.byKey(const Key('workout_weight_e1_1')))
          .controller!
          .text,
      '88.2',
    );
    final controller = tester.widget<TextField>(reps).controller!;
    expect(controller.text, '10.');
    expect(controller.selection.baseOffset, cursor);
  });

  testWidgets('expone etiquetas accesibles de campos, check y anterior', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    try {
      await _pump(
        tester,
        set: const ActiveSet(setNumber: 2, weightKg: 40, reps: 8),
        ghost: const GhostSet(setNumber: 2, weightKg: 40, reps: 12, rir: 9),
      );

      expect(
        find.bySemanticsLabel(RegExp('Peso de la serie 2')),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp('Repeticiones de la serie 2')),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp('RIR de la serie 2')),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp('Completar serie 2')),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel(RegExp('Anterior:.*RIR 9')), findsOneWidget);
    } finally {
      semantics.dispose();
    }
  });
}

Future<GlobalKey<_HarnessState>> _pump(
  WidgetTester tester, {
  required ActiveSet set,
  GhostSet? ghost,
  GhostLoadStatus ghostStatus = GhostLoadStatus.loaded,
  WeightUnit unit = WeightUnit.kg,
  bool compact = false,
  ValueChanged<bool>? onToggle,
}) async {
  final key = GlobalKey<_HarnessState>();
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: _Harness(
            key: key,
            initialSet: set,
            ghost: ghost,
            ghostStatus: ghostStatus,
            unit: unit,
            compact: compact,
            onToggle: onToggle,
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  return key;
}

class _Harness extends StatefulWidget {
  const _Harness({
    super.key,
    required this.initialSet,
    required this.ghost,
    required this.ghostStatus,
    required this.unit,
    required this.compact,
    required this.onToggle,
  });

  final ActiveSet initialSet;
  final GhostSet? ghost;
  final GhostLoadStatus ghostStatus;
  final WeightUnit unit;
  final bool compact;
  final ValueChanged<bool>? onToggle;

  @override
  State<_Harness> createState() => _HarnessState();
}

class _HarnessState extends State<_Harness> {
  late ActiveSet _set = widget.initialSet;
  late WeightUnit _unit = widget.unit;

  void updateUnit(WeightUnit unit) {
    setState(() => _unit = unit);
  }

  @override
  Widget build(BuildContext context) {
    return WorkoutSetRow(
      exerciseId: 'e1',
      set: _set,
      ghost: widget.ghost,
      ghostStatus: widget.ghostStatus,
      unit: _unit,
      compact: widget.compact,
      onChanged: (set) => setState(() => _set = set),
      onToggle: (completed) => widget.onToggle?.call(completed),
    );
  }
}

Future<void> _loadFont(String family, String asset) async {
  final loader = FontLoader(family)..addFont(rootBundle.load(asset));
  await loader.load();
}
