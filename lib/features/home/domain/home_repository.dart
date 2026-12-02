import '../../../core/result/result.dart';
import 'home_insights.dart';

abstract interface class HomeRepository {
  Future<Result<HomeInsights>> fetchInsights({
    required String userId,
    required int weeklyGoal,
    required DateTime now,
    bool forceRefresh = false,
  });
}
