import 'package:trading_app/core/constants/trading_constants.dart';
import 'package:trading_app/core/errors/app_failure.dart';
import 'package:trading_app/core/errors/result.dart';

/// Parses a share quantity. Fractional, signed, and blank input is rejected
/// rather than rounded into an integer.
Result<int> parseShareQuantity(String raw) {
  final text = raw.trim();
  if (text.isEmpty) {
    return const Err(ValidationFailure('Enter a quantity'));
  }
  if (!RegExp(r'^[0-9]+$').hasMatch(text)) {
    return const Err(ValidationFailure('Enter a whole number of shares'));
  }
  if (text.length > 9) {
    return const Err(
      ValidationFailure('Quantity cannot exceed $maxShareQuantity'),
    );
  }
  final value = int.parse(text);
  if (value == 0) {
    return const Err(ValidationFailure('Quantity must be at least 1'));
  }
  if (value > maxShareQuantity) {
    return const Err(
      ValidationFailure('Quantity cannot exceed $maxShareQuantity'),
    );
  }
  return Success(value);
}
