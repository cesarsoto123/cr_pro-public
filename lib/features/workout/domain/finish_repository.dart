import '../../../core/result/result.dart';
import 'finish_models.dart';

abstract interface class FinishRepository {
  Future<Result<FinishResult>> finish(FinishRequest request);
}
