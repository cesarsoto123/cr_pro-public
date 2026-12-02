import '../../../core/result/result.dart';
import 'coach_models.dart';

abstract interface class CoachRepository {
  Future<Result<List<CoachClient>>> fetchClients();
}
