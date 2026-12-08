import 'package:trading_app/core/util/clock.dart';

abstract interface class IdFactory {
  String next(String prefix);
}

class TimeIdFactory implements IdFactory {
  TimeIdFactory(this._clock);

  final Clock _clock;
  int _sequence = 0;

  @override
  String next(String prefix) {
    _sequence += 1;
    return '$prefix-${_clock.now().microsecondsSinceEpoch}-$_sequence';
  }
}
