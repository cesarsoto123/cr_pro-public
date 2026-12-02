import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/app_error.dart';

abstract final class AuthErrorMapper {
  static AppError map(Object error) {
    if (error is AuthException) {
      final message = error.message.toLowerCase();

      if (message.contains('invalid login credentials')) {
        return const AuthError('Correo o contraseña incorrectos.');
      }
      if (message.contains('email not confirmed')) {
        return const AuthError(
          'Debes confirmar tu correo antes de iniciar sesión.',
        );
      }
      if (message.contains('user already registered')) {
        return const AuthError('Ese correo ya está registrado.');
      }
      if (message.contains('password should be')) {
        return const AuthError('La contraseña no cumple los requisitos.');
      }
      if (message.contains('rate limit')) {
        return const AuthError('Demasiados intentos. Espera un momento.');
      }
      if (message.contains('signup is disabled')) {
        return const AuthError('El registro está deshabilitado.');
      }
      if (message.contains('user not found')) {
        return const AuthError('No existe una cuenta con ese correo.');
      }

      return AuthError(error.message);
    }

    if (error is PostgrestException) {
      if (error.code == '42501') {
        return const PermissionError();
      }
      return UnexpectedError(error.message);
    }

    if (error is SocketException || error is TimeoutException) {
      return const NetworkError();
    }

    return const UnexpectedError();
  }
}
