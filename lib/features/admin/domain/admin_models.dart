import '../../auth/domain/user_role.dart';

class AdminUser {
  const AdminUser({
    required this.id,
    required this.email,
    required this.displayName,
    required this.role,
    required this.isActive,
  });

  final String id;
  final String email;
  final String displayName;
  final UserRole role;
  final bool isActive;

  factory AdminUser.fromMap(Map<String, dynamic> map) {
    return AdminUser(
      id: map['id'] as String,
      email: map['email'] as String? ?? '',
      displayName: map['display_name'] as String? ?? '',
      role: UserRole.fromDb(map['role'] as String? ?? 'client'),
      isActive: map['is_active'] as bool? ?? false,
    );
  }

  AdminUser copyWith({UserRole? role, bool? isActive}) {
    return AdminUser(
      id: id,
      email: email,
      displayName: displayName,
      role: role ?? this.role,
      isActive: isActive ?? this.isActive,
    );
  }
}

class CoachClientLink {
  const CoachClientLink({required this.coachId, required this.clientId});

  final String coachId;
  final String clientId;

  factory CoachClientLink.fromMap(Map<String, dynamic> map) {
    return CoachClientLink(
      coachId: map['coach_id'] as String,
      clientId: map['client_id'] as String,
    );
  }
}
