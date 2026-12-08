import 'package:equatable/equatable.dart';

/// A failure the UI can show. Subtypes stay distinct even when the text matches.
sealed class AppFailure extends Equatable {
  const AppFailure(this.message);

  final String message;

  @override
  List<Object?> get props => [runtimeType, message];
}

final class ValidationFailure extends AppFailure {
  const ValidationFailure(super.message);
}

final class InsufficientCashFailure extends AppFailure {
  const InsufficientCashFailure(super.message);
}

final class InsufficientQuantityFailure extends AppFailure {
  const InsufficientQuantityFailure(super.message);
}

final class MissingQuoteFailure extends AppFailure {
  const MissingQuoteFailure(super.message);
}

final class StorageFailure extends AppFailure {
  const StorageFailure(super.message);
}

final class NotFoundFailure extends AppFailure {
  const NotFoundFailure(super.message);
}
