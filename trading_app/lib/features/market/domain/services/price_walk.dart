import 'dart:math';

import 'package:trading_app/core/constants/trading_constants.dart';

/// Bounded random walk in paise.
///
/// A null [forcedDelta] uses [random]: about one tick in ten is unchanged,
/// otherwise the step is 1–12 basis points and the sign is random.
/// The result is clamped to the documented price band.
int nextMockPrice({
  required int price,
  required Random random,
  int? forcedDelta,
}) {
  final delta = forcedDelta ?? _randomDelta(price, random);
  var next = price + delta;
  if (next < minimumPricePaise) {
    next = minimumPricePaise;
  } else if (next > maximumPricePaise) {
    next = maximumPricePaise;
  }
  return next;
}

int _randomDelta(int price, Random random) {
  if (random.nextInt(10) == 0) {
    return 0;
  }
  final basisPoints = 1 + random.nextInt(12);
  var step = (price * basisPoints) ~/ 10000;
  if (step < 1) {
    step = 1;
  }
  return random.nextBool() ? step : -step;
}
