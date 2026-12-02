import 'package:cr_pro/features/admin/domain/admin_models.dart';
import 'package:cr_pro/features/auth/domain/user_role.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('AdminUser.fromMap mapea rol y estado', () {
    final user = AdminUser.fromMap({
      'id': 'u1',
      'email': 'coach@example.com',
      'display_name': 'Coach Demo',
      'role': 'coach',
      'is_active': true,
    });

    expect(user.id, 'u1');
    expect(user.displayName, 'Coach Demo');
    expect(user.role, UserRole.coach);
    expect(user.isActive, isTrue);
  });

  test('AdminUser.copyWith actualiza rol y estado', () {
    const user = AdminUser(
      id: 'u1',
      email: 'user@example.com',
      displayName: 'Usuario',
      role: UserRole.client,
      isActive: true,
    );

    final updated = user.copyWith(role: UserRole.admin, isActive: false);

    expect(updated.role, UserRole.admin);
    expect(updated.isActive, isFalse);
  });

  test('CoachClientLink.fromMap mapea ids', () {
    final link = CoachClientLink.fromMap({
      'coach_id': 'coach-1',
      'client_id': 'client-1',
    });

    expect(link.coachId, 'coach-1');
    expect(link.clientId, 'client-1');
  });
}
