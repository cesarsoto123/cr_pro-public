import 'dart:io';

import 'package:cr_pro/core/data/flutter_isolate_name_server.dart';
import 'package:cr_pro/features/workout/data/isolated_hive_active_session_repository.dart';
import 'package:cr_pro/features/workout/data/isolated_hive_workout_runtime_store.dart';
import 'package:cr_pro/features/workout/domain/workout_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory dir;
  late IsolatedBox<dynamic> box;
  late IsolatedHiveActiveSessionRepository repository;
  late IsolatedHiveWorkoutRuntimeStore runtime;

  setUpAll(() async {
    dir = await Directory.systemTemp.createTemp('crpro_hive_test_');
    await IsolatedHive.init(
      dir.path,
      isolateNameServer: const FlutterIsolateNameServer(),
    );
    box = await IsolatedHive.openBox<dynamic>('active_session_test');
    repository = IsolatedHiveActiveSessionRepository(box);
    runtime = IsolatedHiveWorkoutRuntimeStore(box);
  });

  tearDownAll(() async {
    await IsolatedHive.close();
    if (await dir.exists()) {
      await dir.delete(recursive: true);
    }
  });

  setUp(() async {
    await box.clear();
  });

  test('guarda, carga, limpia y emite changes', () async {
    final firstChange = repository.changes.first;

    await repository.save(_session());
    await firstChange;

    final loaded = await repository.load();
    expect(loaded?.clientSessionId, 's1');

    await repository.clear();
    expect(await repository.load(), isNull);
  });

  test('comparte foreground y la lápida de sesión', () async {
    expect(await runtime.readForeground(), isTrue);

    await runtime.setForeground(false);
    expect(await runtime.readForeground(), isFalse);

    await runtime.markClosed('s1');
    expect(await runtime.readClosedSessionId(), 's1');
  });
}

ActiveSession _session() {
  return const ActiveSession(
    clientSessionId: 's1',
    title: 'Pull PPL',
    startedAtMs: 1000,
    exercises: <ActiveExercise>[
      ActiveExercise(
        exerciseId: 'e1',
        name: 'Remo',
        sortOrder: 1,
        sets: <ActiveSet>[ActiveSet(setNumber: 1, reps: 10)],
      ),
    ],
  );
}
