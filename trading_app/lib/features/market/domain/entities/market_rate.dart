import 'package:trading_app/core/constants/trading_constants.dart';

enum MarketRate { normal, stress, extreme }

extension MarketRateInterval on MarketRate {
  Duration get interval => switch (this) {
    MarketRate.normal => normalTickInterval,
    MarketRate.stress => stressTickInterval,
    MarketRate.extreme => extremeTickInterval,
  };
}
