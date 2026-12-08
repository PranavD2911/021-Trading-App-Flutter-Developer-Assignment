import 'dart:async';
import 'dart:math';

import 'package:trading_app/core/constants/stock_universe.dart';
import 'package:trading_app/core/util/clock.dart';
import 'package:trading_app/core/util/value_stream.dart';
import 'package:trading_app/features/market/domain/entities/market_rate.dart';
import 'package:trading_app/features/market/domain/entities/market_snapshot.dart';
import 'package:trading_app/features/market/domain/entities/quote.dart';
import 'package:trading_app/features/market/domain/repositories/market_data_repository.dart';
import 'package:trading_app/features/market/domain/services/price_walk.dart';
import 'package:trading_app/features/market/domain/services/seed_snapshot.dart';

typedef ForcedDelta = int Function(String symbol, int ltpPaise, int tickIndex);

/// Single mock producer. [advance] updates the cache and then publishes.
class MockMarketRepository implements MarketDataRepository {
  MockMarketRepository({
    Random? random,
    Clock? clock,
    DateTime? openedAt,
    this.forcedDelta,
    MarketRate initialRate = MarketRate.normal,
  }) : _random = random ?? Random(),
       _clock = clock ?? const SystemClock(),
       _rate = initialRate {
    final opened = openedAt ?? _clock.now();
    _values = ValueStream<MarketSnapshot>(seedMarketSnapshot(opened));
    for (final symbol in StockUniverse.symbols) {
      _ticksBySymbol[symbol] = 0;
    }
  }

  final Random _random;
  final Clock _clock;
  final ForcedDelta? forcedDelta;
  late final ValueStream<MarketSnapshot> _values;
  final Map<String, int> _ticksBySymbol = <String, int>{};

  Timer? _timer;
  MarketRate _rate;
  var _cursor = 0;
  var _started = false;
  var _paused = false;
  var _disposed = false;

  @override
  MarketSnapshot get current => _values.value;

  @override
  MarketRate get rate => _rate;

  @override
  bool get isRunning => _timer != null;

  int ticksFor(String symbol) => _ticksBySymbol[symbol] ?? 0;

  @override
  Stream<MarketSnapshot> watch() => _values.watch();

  @override
  Stream<Quote> watchSymbol(String symbol) {
    return watch()
        .map((snapshot) => snapshot.quoteFor(symbol))
        .where((quote) => quote != null)
        .cast<Quote>();
  }

  @override
  Quote? quoteFor(String symbol) => current.quoteFor(symbol);

  @override
  void setRate(MarketRate rate) {
    _rate = rate;
    if (_started) {
      _armTimer();
    }
  }

  @override
  void start() {
    if (_disposed || _started) {
      return;
    }
    _started = true;
    _paused = false;
    _armTimer();
  }

  @override
  void pause() {
    if (!_started || _disposed) {
      return;
    }
    _paused = true;
    _timer?.cancel();
    _timer = null;
  }

  @override
  void resume() {
    if (!_started || _disposed) {
      return;
    }
    if (!_paused && _timer != null) {
      return;
    }
    _paused = false;
    _armTimer();
  }

  /// Publishes one round-robin tick. The cache is replaced before listeners run.
  void advance() {
    if (_disposed) {
      return;
    }
    final symbol = StockUniverse.symbols[_cursor];
    _cursor = (_cursor + 1) % StockUniverse.symbols.length;
    final previous = current.quoteFor(symbol);
    if (previous == null) {
      return;
    }
    final tickIndex = _ticksBySymbol[symbol] ?? 0;
    final nextPrice = nextMockPrice(
      price: previous.ltpPaise,
      random: _random,
      forcedDelta: forcedDelta?.call(symbol, previous.ltpPaise, tickIndex),
    );
    _ticksBySymbol[symbol] = tickIndex + 1;
    final sequence = current.revision + 1;
    final quote = Quote(
      symbol: symbol,
      ltpPaise: nextPrice,
      referenceClosePaise: previous.referenceClosePaise,
      previousLtpPaise: previous.ltpPaise,
      timestamp: _clock.now(),
      sequence: sequence,
    );
    final quotes = Map<String, Quote>.from(current.quotes);
    quotes[symbol] = quote;
    _values.value = MarketSnapshot(
      quotes: Map.unmodifiable(quotes),
      revision: sequence,
    );
  }

  void _armTimer() {
    _timer?.cancel();
    _timer = null;
    if (_disposed || _paused || !_started) {
      return;
    }
    _timer = Timer.periodic(_rate.interval, (_) => advance());
  }

  @override
  void dispose() {
    _disposed = true;
    _started = false;
    _timer?.cancel();
    _timer = null;
    _values.close();
  }
}
