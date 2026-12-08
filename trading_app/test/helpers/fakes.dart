import 'package:trading_app/core/constants/trading_constants.dart';
import 'package:trading_app/core/util/clock.dart';
import 'package:trading_app/core/util/id_factory.dart';
import 'package:trading_app/core/util/value_stream.dart';
import 'package:trading_app/features/market/domain/entities/market_rate.dart';
import 'package:trading_app/features/market/domain/entities/market_snapshot.dart';
import 'package:trading_app/features/market/domain/entities/quote.dart';
import 'package:trading_app/features/market/domain/repositories/market_data_repository.dart';
import 'package:trading_app/features/market/domain/services/seed_snapshot.dart';
import 'package:trading_app/features/trading/data/datasources/account_local_data_source.dart';
import 'package:trading_app/features/trading/domain/entities/account_snapshot.dart';
import 'package:trading_app/features/trading/domain/entities/holding.dart';
import 'package:trading_app/features/trading/domain/entities/order_record.dart';
import 'package:trading_app/features/watchlist/data/datasources/sqlite_watchlist_data_source.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist.dart';

class ManualClock implements Clock {
  ManualClock(this.current);

  DateTime current;

  @override
  DateTime now() => current;
}

class SequentialIds implements IdFactory {
  int _n = 0;

  @override
  String next(String prefix) => '$prefix-${++_n}';
}

class FakeMarketRepository implements MarketDataRepository {
  FakeMarketRepository({DateTime? openedAt})
    : _values = ValueStream<MarketSnapshot>(
        seedMarketSnapshot(openedAt ?? DateTime.utc(2026, 1, 1)),
      );

  final ValueStream<MarketSnapshot> _values;
  MarketRate _rate = MarketRate.normal;
  var _running = false;

  @override
  MarketSnapshot get current => _values.value;

  @override
  MarketRate get rate => _rate;

  @override
  bool get isRunning => _running;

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

  void setLtp(String symbol, int ltpPaise) {
    final previous = current.quoteFor(symbol);
    if (previous == null) {
      throw StateError('Unknown symbol $symbol');
    }
    final sequence = current.revision + 1;
    final quote = Quote(
      symbol: symbol,
      ltpPaise: ltpPaise,
      referenceClosePaise: previous.referenceClosePaise,
      previousLtpPaise: previous.ltpPaise,
      timestamp: previous.timestamp,
      sequence: sequence,
    );
    final quotes = Map<String, Quote>.from(current.quotes);
    quotes[symbol] = quote;
    _values.value = MarketSnapshot(
      quotes: Map.unmodifiable(quotes),
      revision: sequence,
    );
  }

  @override
  void setRate(MarketRate rate) => _rate = rate;

  @override
  void start() => _running = true;

  @override
  void pause() => _running = false;

  @override
  void resume() => _running = true;

  @override
  void dispose() => _values.close();
}

class MemoryAccountDataSource implements AccountLocalDataSource {
  MemoryAccountDataSource({this.cashPaise = initialCashPaise});

  int cashPaise;
  final Map<String, Holding> holdings = <String, Holding>{};
  final List<OrderRecord> orders = <OrderRecord>[];
  var fail = false;
  void Function()? onCommit;

  @override
  Future<AccountSnapshot> load() async {
    return AccountSnapshot(
      cashPaise: cashPaise,
      holdings: Map<String, Holding>.unmodifiable(
        Map<String, Holding>.from(holdings),
      ),
      orders: List<OrderRecord>.unmodifiable(List<OrderRecord>.from(orders)),
      revision: 0,
    );
  }

  @override
  Future<void> commitTrade({
    required int cashPaise,
    required Holding? upsert,
    required String? deleteSymbol,
    required OrderRecord order,
  }) async {
    onCommit?.call();
    if (fail) {
      throw StateError('injected failure');
    }
    if (orders.any((existing) => existing.id == order.id)) {
      throw DuplicateOrderException(order.id);
    }
    this.cashPaise = cashPaise;
    if (deleteSymbol != null) {
      holdings.remove(deleteSymbol);
    }
    if (upsert != null) {
      holdings[upsert.symbol] = upsert;
    }
    orders.insert(0, order);
  }

  @override
  Future<OrderRecord?> findOrder(String id) async {
    for (final order in orders) {
      if (order.id == id) {
        return order;
      }
    }
    return null;
  }
}

class MemoryWatchlistDataSource implements WatchlistLocalDataSource {
  final List<Watchlist> lists = <Watchlist>[];
  String? activeId;
  var fail = false;

  void _gate() {
    if (fail) {
      throw StateError('injected failure');
    }
  }

  @override
  Future<StoredWatchlists> load() async {
    return StoredWatchlists(
      lists: List<Watchlist>.unmodifiable(lists),
      activeId: activeId,
    );
  }

  @override
  Future<void> insertWatchlist({
    required String id,
    required String name,
    required String activeId,
  }) async {
    _gate();
    lists.add(Watchlist(id: id, name: name, symbols: const []));
    this.activeId = activeId;
  }

  @override
  Future<void> rename(String id, String name) async {
    _gate();
    final index = lists.indexWhere((list) => list.id == id);
    lists[index] = lists[index].copyWith(name: name);
  }

  @override
  Future<void> deleteWatchlist({
    required String id,
    required String? activeId,
  }) async {
    _gate();
    lists.removeWhere((list) => list.id == id);
    this.activeId = activeId;
  }

  @override
  Future<void> setActive(String? activeId) async {
    _gate();
    this.activeId = activeId;
  }

  @override
  Future<void> replaceSymbols(String watchlistId, List<String> symbols) async {
    _gate();
    final index = lists.indexWhere((list) => list.id == watchlistId);
    lists[index] = lists[index].copyWith(
      symbols: List<String>.unmodifiable(symbols),
    );
  }
}
