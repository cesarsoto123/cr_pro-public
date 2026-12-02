import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_error.dart';

abstract final class SupabaseErrorMapper {
  static AppError map(Object error, {String? duplicateMessage}) {
    if (error is PostgrestException) {
      if (error.code == '23505') {
        return ValidationError(
          duplicateMessage ?? 'Ya existe un registro con esos datos.',
        );
      }
      if (error.code == '42501') {
        return const PermissionError();
      }
      return UnexpectedError(error.message);
    }

    if (error is AuthException) {
      return AuthError(error.message);
    }

    if (error is SocketException || error is TimeoutException) {
      return const NetworkError();
    }

    return const UnexpectedError();
  }
}
