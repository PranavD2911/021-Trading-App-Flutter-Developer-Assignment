/// Authoritative money math. Amounts are integer paise. Doubles are not used.
library;

/// Rejects a product that does not fit in 62 bits.
int? multiplyMoney(int left, int right) {
  if (left < 0 || right < 0) {
    return null;
  }
  final product = BigInt.from(left) * BigInt.from(right);
  if (product.bitLength > 62) {
    return null;
  }
  return product.toInt();
}

/// Half away from zero. [denominator] must be positive.
int roundHalfAwayFromZero(BigInt numerator, BigInt denominator) {
  if (denominator <= BigInt.zero) {
    throw ArgumentError.value(denominator, 'denominator', 'must be positive');
  }
  final negative = numerator.isNegative;
  final rounded =
      (numerator.abs() + (denominator ~/ BigInt.two)) ~/ denominator;
  final value = rounded.toInt();
  return negative ? -value : value;
}

int roundHalfUpPositive(int numerator, int denominator) {
  if (numerator < 0 || denominator <= 0) {
    throw ArgumentError(
      'expected a non-negative numerator and a positive denominator',
    );
  }
  return roundHalfAwayFromZero(
    BigInt.from(numerator),
    BigInt.from(denominator),
  );
}

/// Paise of [oldCost] allocated to a sale.
///
/// A partial sale uses `roundHalfAwayFromZero(oldCost × soldQty / oldQty)`.
/// A full sale returns the entire remaining cost so the books stay exact.
/// One-paise residuals stay in the unsold cost basis instead of being
/// created by `rounded average × quantity`.
int allocateCost({
  required int oldCost,
  required int soldQty,
  required int oldQty,
}) {
  if (oldQty <= 0 || soldQty <= 0 || soldQty > oldQty || oldCost < 0) {
    throw ArgumentError('invalid cost allocation');
  }
  if (soldQty == oldQty) {
    return oldCost;
  }
  final allocated = roundHalfAwayFromZero(
    BigInt.from(oldCost) * BigInt.from(soldQty),
    BigInt.from(oldQty),
  );
  if (allocated < 0 || allocated > oldCost) {
    throw StateError('allocated cost out of range');
  }
  return allocated;
}

/// Display-only average. Do not multiply this back into cost basis.
int averageCostPaise(int costBasisPaise, int quantity) {
  if (quantity <= 0) {
    return 0;
  }
  return roundHalfUpPositive(costBasisPaise, quantity);
}

/// Hundredths of a percent. 15.52% is 1552. Null when [denominator] is 0.
int? percentHundredths(int numerator, int denominator) {
  if (denominator == 0) {
    return null;
  }
  if (denominator < 0) {
    throw ArgumentError.value(denominator, 'denominator', 'must be >= 0');
  }
  return roundHalfAwayFromZero(
    BigInt.from(numerator) * BigInt.from(10000),
    BigInt.from(denominator),
  );
}

String groupIndianDigits(int value) {
  final digits = value.abs().toString();
  if (digits.length <= 3) {
    return digits;
  }
  final lastThreeIndex = digits.length - 3;
  final lastThree = digits.substring(lastThreeIndex);
  var prefix = digits.substring(0, lastThreeIndex);
  final parts = <String>[];
  while (prefix.length > 2) {
    parts.insert(0, prefix.substring(prefix.length - 2));
    prefix = prefix.substring(0, prefix.length - 2);
  }
  if (prefix.isNotEmpty) {
    parts.insert(0, prefix);
  }
  return '${parts.join(',')},$lastThree';
}

String formatInrPaise(int paise, {bool signed = false}) {
  final negative = paise < 0;
  final absolute = paise.abs();
  final text =
      '${groupIndianDigits(absolute ~/ 100)}.${(absolute % 100).toString().padLeft(2, '0')}';
  if (negative) {
    return '-₹$text';
  }
  if (signed && paise > 0) {
    return '+₹$text';
  }
  return '₹$text';
}

/// Formats hundredths of a percent. Null becomes an em dash, never NaN.
String formatSignedPercent(int? hundredths) {
  if (hundredths == null) {
    return '—';
  }
  final sign = hundredths > 0
      ? '+'
      : hundredths < 0
      ? '-'
      : '';
  final absolute = hundredths.abs();
  final fraction = (absolute % 100).toString().padLeft(2, '0');
  return '$sign${absolute ~/ 100}.$fraction%';
}

String formatTimestamp(DateTime timestamp) {
  final local = timestamp.toLocal();
  String two(int value) => value.toString().padLeft(2, '0');
  return '${local.year}-${two(local.month)}-${two(local.day)} '
      '${two(local.hour)}:${two(local.minute)}:${two(local.second)}';
}
