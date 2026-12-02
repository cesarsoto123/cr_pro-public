import 'dart:io';

import 'package:cr_pro/core/errors/app_error.dart';
import 'package:cr_pro/features/auth/data/auth_error_mapper.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('mapea credenciales inválidas', () {
    final error = AuthErrorMapper.map(
      const AuthException('Invalid login credentials'),
    );

    expect(error, isA<AuthError>());
    expect(error.message, contains('Correo o contraseña'));
  });

  test('mapea correo no confirmado', () {
    final error = AuthErrorMapper.map(
      const AuthException('Email not confirmed'),
    );

    expect(error, isA<AuthError>());
    expect(error.message, contains('confirmar tu correo'));
  });

  test('mapea correo ya registrado', () {
    final error = AuthErrorMapper.map(
      const AuthException('User already registered'),
    );

    expect(error, isA<AuthError>());
    expect(error.message, contains('ya está registrado'));
  });

  test('mapea error de red', () {
    final error = AuthErrorMapper.map(const SocketException('sin conexión'));

    expect(error, isA<NetworkError>());
  });
}
