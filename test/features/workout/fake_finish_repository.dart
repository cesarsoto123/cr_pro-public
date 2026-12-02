import 'package:cr_pro/core/result/result.dart';
import 'package:cr_pro/features/workout/domain/finish_models.dart';
import 'package:cr_pro/features/workout/domain/finish_repository.dart';

class FakeFinishRepository implements FinishRepository {
  FinishRequest? lastRequest;
  Result<FinishResult> result = const Ok(FinishResult(sessionId: 'session-1'));

  String? get lastTemplateMode => lastRequest?.templateMode;

  @override
  Future<Result<FinishResult>> finish(FinishRequest request) async {
    lastRequest = request;
    return result;
  }
}
