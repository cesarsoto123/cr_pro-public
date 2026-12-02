import 'package:cr_pro/features/auth/domain/auth_validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AuthValidators.email', () {
    test('rechaza vacío', () {
      expect(AuthValidators.email(''), isNotNull);
    });

    test('rechaza inválido', () {
      expect(AuthValidators.email('no-es-correo'), isNotNull);
    });

    test('acepta válido', () {
      expect(AuthValidators.email('cliente@example.com'), isNull);
    });
  });

  group('AuthValidators.password', () {
    test('rechaza vacío', () {
      expect(AuthValidators.password(''), isNotNull);
    });

    test('rechaza menos de 8 caracteres', () {
      expect(AuthValidators.password('Ab1'), isNotNull);
    });

    test('rechaza sin número', () {
      expect(AuthValidators.password('Password'), isNotNull);
    });

    test('rechaza sin letra', () {
      expect(AuthValidators.password('12345678'), isNotNull);
    });

    test('acepta válido', () {
      expect(AuthValidators.password('Password1'), isNull);
    });
  });

  group('AuthValidators.displayName', () {
    test('rechaza vacío', () {
      expect(AuthValidators.displayName('   '), isNotNull);
    });

    test('rechaza más de 100 caracteres', () {
      expect(AuthValidators.displayName('a' * 101), isNotNull);
    });

    test('acepta válido', () {
      expect(AuthValidators.displayName('César'), isNull);
    });
  });

  group('AuthValidators.confirmPassword', () {
    test('rechaza vacío', () {
      expect(AuthValidators.confirmPassword('', 'Password1'), isNotNull);
    });

    test('rechaza diferente', () {
      expect(
        AuthValidators.confirmPassword('Password2', 'Password1'),
        isNotNull,
      );
    });

    test('acepta igual', () {
      expect(AuthValidators.confirmPassword('Password1', 'Password1'), isNull);
    });
  });
}
