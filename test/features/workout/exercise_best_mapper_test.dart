import 'package:cr_pro/core/result/result.dart';
import 'package:cr_pro/features/workout/data/exercise_bests_providers.dart';
import 'package:cr_pro/features/workout/data/supabase_exercise_bests_repository.dart';
import 'package:cr_pro/features/workout/domain/exercise_best.dart';
import 'package:cr_pro/features/workout/domain/exercise_bests_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('ExerciseBest', () {
    test('fromMap mapea la fila del RPC y normaliza numéricos', () {
      final best = ExerciseBest.fromMap({
        'exercise_id': 'e1',
        'max_weight_kg': 100,
        'reps_at_max_weight': 5,
        'max_reps': 12,
        'weight_at_max_reps': 80.5,
      });

      expect(best.exerciseId, 'e1');
      expect(best.maxWeightKg, 100.0);
      expect(best.repsAtMaxWeight, 5);
      expect(best.maxReps, 12);
      expect(best.weightAtMaxReps, 80.5);
    });
  });

  group('SupabaseExerciseBestsRepository', () {
    test('mapRows mapea la respuesta del RPC', () {
      final bests = SupabaseExerciseBestsRepository.mapRows([
        {
          'exercise_id': 'e1',
          'max_weight_kg': 100,
          'reps_at_max_weight': 5,
          'max_reps': 12,
          'weight_at_max_reps': 80.5,
        },
        {
          'exercise_id': 'e2',
          'max_weight_kg': 60,
          'reps_at_max_weight': 10,
          'max_reps': 15,
          'weight_at_max_reps': 50,
        },
      ]);

      expect(bests, hasLength(2));
      expect(bests[0].exerciseId, 'e1');
      expect(bests[0].maxWeightKg, 100);
      expect(bests[1].exerciseId, 'e2');
      expect(bests[1].weightAtMaxReps, 50);
    });

    test('fetchBests con lista vacía devuelve una lista vacía', () async {
      final repository = SupabaseExerciseBestsRepository(
        _ThrowingSupabaseClient(),
      );

      final result = await repository.fetchBests(const []);

      expect(result, isA<Ok<List<ExerciseBest>>>());
      expect((result as Ok<List<ExerciseBest>>).value, isEmpty);
    });

    test('fetchBests traduce un error del RPC a Failure', () async {
      final repository = SupabaseExerciseBestsRepository(
        _ThrowingSupabaseClient(),
      );

      final result = await repository.fetchBests(const ['e1']);

      expect(result, isA<Failure<List<ExerciseBest>>>());
    });
  });

  group('exerciseBestsProvider', () {
    test('ordena y une los IDs como clave y devuelve la lista', () async {
      final repository = _FakeExerciseBestsRepository([
        const ExerciseBest(
          exerciseId: 'e1',
          maxWeightKg: 100,
          repsAtMaxWeight: 5,
          maxReps: 12,
          weightAtMaxReps: 80,
        ),
      ]);
      final container = ProviderContainer(
        overrides: [
          exerciseBestsRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);

      final key = exerciseBestsKey(['e2', 'e1', 'e2']);

      expect(key, 'e1,e2');

      final bests = await container.read(exerciseBestsProvider(key).future);

      expect(bests, hasLength(1));
      expect(bests.single.exerciseId, 'e1');
      expect(repository.requestedIds, ['e1', 'e2']);
    });
  });
}

class _ThrowingSupabaseClient extends SupabaseClient {
  _ThrowingSupabaseClient() : super('https://example.supabase.co', 'test-key');

  @override
  PostgrestFilterBuilder<T> rpc<T>(
    String fn, {
    Map<String, dynamic>? params,
    get = false,
  }) {
    throw Exception('RPC failed');
  }
}

class _FakeExerciseBestsRepository implements ExerciseBestsRepository {
  _FakeExerciseBestsRepository(this.bests);

  final List<ExerciseBest> bests;
  List<String> requestedIds = const [];

  @override
  Future<Result<List<ExerciseBest>>> fetchBests(
    List<String> exerciseIds,
  ) async {
    requestedIds = List.unmodifiable(exerciseIds);
    return Ok(bests);
  }
}
