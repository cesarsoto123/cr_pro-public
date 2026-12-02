import '../domain/user_profile.dart';
import '../domain/user_role.dart';
import '../domain/weight_unit.dart';

abstract final class UserProfileMapper {
  static UserProfile fromMap(Map<String, dynamic> map) {
    return UserProfile(
      id: map['id'] as String,
      email: map['email'] as String? ?? '',
      displayName: map['display_name'] as String? ?? '',
      role: UserRole.fromDb(map['role'] as String? ?? 'client'),
      preferredUnit: WeightUnit.fromDb(
        map['preferred_unit'] as String? ?? 'lb',
      ),
      isActive: map['is_active'] as bool? ?? false,
      weeklyGoal: map['weekly_goal'] as int? ?? 4,
    );
  }
}
