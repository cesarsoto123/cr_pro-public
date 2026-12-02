import 'package:cr_pro/features/auth/data/user_profile_mapper.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('lee weekly_goal y usa 4 por defecto', () {
    final withGoal = UserProfileMapper.fromMap({
      'id': 'u1',
      'email': 'a@b.com',
      'display_name': 'César',
      'role': 'client',
      'preferred_unit': 'lb',
      'is_active': true,
      'weekly_goal': 5,
    });
    expect(withGoal.weeklyGoal, 5);

    final withoutGoal = UserProfileMapper.fromMap({
      'id': 'u1',
      'email': 'a@b.com',
      'display_name': 'César',
      'role': 'client',
      'preferred_unit': 'lb',
      'is_active': true,
    });
    expect(withoutGoal.weeklyGoal, 4);
  });
}
