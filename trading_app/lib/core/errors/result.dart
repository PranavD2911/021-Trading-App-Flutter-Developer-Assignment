import 'package:trading_app/core/errors/app_failure.dart';

/// Success value or a typed [AppFailure]. Domain code returns this instead of throwing.
sealed class Result<T> {
  const Result();
}

final class Success<T> extends Result<T> {
  const Success(this.value);

  final T value;
}

final class Err<T> extends Result<T> {
  const Err(this.failure);

  final AppFailure failure;
}
