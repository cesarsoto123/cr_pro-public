import '../errors/app_error.dart';

sealed class Result<T> {
  const Result();

  const factory Result.ok(T value) = Ok<T>;

  const factory Result.failure(AppError error) = Failure<T>;

  bool get isOk => this is Ok<T>;

  bool get isFailure => this is Failure<T>;
}

final class Ok<T> extends Result<T> {
  const Ok(this.value);

  final T value;
}

final class Failure<T> extends Result<T> {
  const Failure(this.error);

  final AppError error;
}
