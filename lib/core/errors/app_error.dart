sealed class AppError {
  const AppError(this.message);

  final String message;
}

final class AuthError extends AppError {
  const AuthError(super.message);
}

final class NetworkError extends AppError {
  const NetworkError([super.message = 'No hay conexión a internet']);
}

final class ValidationError extends AppError {
  const ValidationError(super.message);
}

final class PermissionError extends AppError {
  const PermissionError([super.message = 'No tienes permiso para esta acción']);
}

final class UnexpectedError extends AppError {
  const UnexpectedError([super.message = 'Ocurrió un error inesperado']);
}
