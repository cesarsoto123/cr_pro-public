import 'user_role.dart';
import 'weight_unit.dart';

class UserProfile {
  const UserProfile({
    required this.id,
    required this.email,
    required this.displayName,
    required this.role,
    required this.preferredUnit,
    required this.isActive,
    this.weeklyGoal = 4,
  });

  final String id;
  final String email;
  final String displayName;
  final UserRole role;
  final WeightUnit preferredUnit;
  final bool isActive;
  final int weeklyGoal;

  UserProfile copyWith({
    String? displayName,
    WeightUnit? preferredUnit,
    int? weeklyGoal,
  }) {
    return UserProfile(
      id: id,
      email: email,
      displayName: displayName ?? this.displayName,
      role: role,
      preferredUnit: preferredUnit ?? this.preferredUnit,
      isActive: isActive,
      weeklyGoal: weeklyGoal ?? this.weeklyGoal,
    );
  }
}
