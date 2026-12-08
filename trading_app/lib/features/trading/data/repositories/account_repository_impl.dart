import 'package:trading_app/core/errors/app_failure.dart';
import 'package:trading_app/core/errors/result.dart';
import 'package:trading_app/core/util/clock.dart';
import 'package:trading_app/core/util/mutex.dart';
import 'package:trading_app/core/util/value_stream.dart';
import 'package:trading_app/features/market/domain/repositories/market_data_repository.dart';
import 'package:trading_app/features/trading/data/datasources/account_local_data_source.dart';
import 'package:trading_app/features/trading/domain/entities/account_snapshot.dart';
import 'package:trading_app/features/trading/domain/entities/holding.dart';
import 'package:trading_app/features/trading/domain/entities/order_receipt.dart';
import 'package:trading_app/features/trading/domain/entities/order_side.dart';
import 'package:trading_app/features/trading/domain/entities/place_order_request.dart';
import 'package:trading_app/features/trading/domain/repositories/account_repository.dart';
import 'package:trading_app/features/trading/domain/services/trade_calculator.dart';

class AccountRepositoryImpl implements AccountRepository {
  AccountRepositoryImpl._({
    required this._local,
    required this._market,
    required this._clock,
    required AccountSnapshot current,
  }) : _accounts = ValueStream(current);

  final AccountLocalDataSource _local;
  final MarketDataRepository _market;
  final Clock _clock;
  final Mutex _mutex = Mutex();
  final ValueStream<AccountSnapshot> _accounts;
  final Map<String, OrderReceipt> _receipts = <String, OrderReceipt>{};

  static Future<AccountRepositoryImpl> open({
    required AccountLocalDataSource local,
    required MarketDataRepository market,
    required Clock clock,
  }) async {
    final current = await local.load();
    final repository = AccountRepositoryImpl._(
      local: local,
      market: market,
      clock: clock,
      current: current,
    );
    for (final order in current.orders) {
      repository._receipts[order.id] = OrderReceipt.fromOrder(order);
    }
    return repository;
  }

  @override
  AccountSnapshot get current => _accounts.value;

  @override
  Stream<AccountSnapshot> watch() => _accounts.watch();

  @override
  Future<Result<OrderReceipt>> placeOrder(PlaceOrderRequest request) {
    return _mutex.synchronized(() async {
      final existing = _receipts[request.requestId];
      if (existing != null) {
        return Success(existing);
      }

      // Captured before any await that could observe a newer tick.
      final quote = _market.quoteFor(request.symbol);
      if (quote == null) {
        return const Err(MissingQuoteFailure('Live price is unavailable'));
      }
      final fillPricePaise = quote.ltpPaise;
      final executedAt = _clock.now();
      final computed = executeTrade(
        account: current,
        request: request,
        fillPricePaise: fillPricePaise,
        executedAt: executedAt,
      );
      if (computed is Err<TradeOutcome>) {
        return Err(computed.failure);
      }
      final outcome = (computed as Success<TradeOutcome>).value;
      final previous = current.holdingFor(request.symbol);
      final nextHolding = outcome.snapshot.holdingFor(request.symbol);
      final deleteSymbol = _deletedSymbol(
        side: request.side,
        symbol: request.symbol,
        previous: previous,
        next: nextHolding,
      );
      try {
        await _local.commitTrade(
          cashPaise: outcome.snapshot.cashPaise,
          upsert: nextHolding,
          deleteSymbol: deleteSymbol,
          order: outcome.snapshot.orders.first,
        );
      } on DuplicateOrderException {
        final stored = await _local.findOrder(request.requestId);
        if (stored != null) {
          final receipt = OrderReceipt.fromOrder(stored);
          _receipts[request.requestId] = receipt;
          return Success(receipt);
        }
        return const Err(
          StorageFailure(
            'Could not save the order. Your cash and holdings were not changed.',
          ),
        );
      } catch (_) {
        return const Err(
          StorageFailure(
            'Could not save the order. Your cash and holdings were not changed.',
          ),
        );
      }

      _receipts[request.requestId] = outcome.receipt;
      _accounts.value = outcome.snapshot;
      return Success(outcome.receipt);
    });
  }

  String? _deletedSymbol({
    required OrderSide side,
    required String symbol,
    required Holding? previous,
    required Holding? next,
  }) {
    if (side == OrderSide.sell && previous != null && next == null) {
      return symbol;
    }
    return null;
  }

  @override
  Future<void> dispose() async {
    _accounts.close();
  }
}
