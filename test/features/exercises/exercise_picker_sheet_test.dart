import 'package:cr_pro/app/theme.dart';
import 'package:cr_pro/features/exercises/data/exercise_providers.dart';
import 'package:cr_pro/features/exercises/presentation/exercise_picker_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_exercise_repository.dart';

void main() {
  testWidgets('crea un ejercicio privado desde el selector', (tester) async {
    tester.view.physicalSize = const Size(440 * 3, 1400 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repository = FakeExerciseRepository();
    String? picked;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [exerciseRepositoryProvider.overrideWithValue(repository)],
        child: MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: ElevatedButton(
                  key: const Key('open_picker'),
                  onPressed: () async {
                    final exercise = await showExercisePicker(
                      context,
                      excludedIds: const {},
                    );
                    picked = exercise?.name;
                  },
                  child: const Text('Abrir selector'),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('open_picker')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('exercise_picker_search')),
      'Remo Pendlay',
    );
    await tester.pump();

    expect(find.text('Crear "Remo Pendlay"'), findsWidgets);

    await tester.tap(find.byKey(const Key('exercise_picker_create')));
    await tester.pumpAndSettle();

    expect(find.text('Nuevo ejercicio'), findsOneWidget);

    await tester.tap(find.byKey(const Key('exercise_save')));
    await tester.pumpAndSettle();

    expect(picked, 'Remo Pendlay');
    expect(
      repository.exercises.any(
        (exercise) => exercise.name == 'Remo Pendlay' && exercise.isCustom,
      ),
      isTrue,
    );
  });
}
