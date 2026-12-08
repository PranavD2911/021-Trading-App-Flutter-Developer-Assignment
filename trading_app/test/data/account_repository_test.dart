import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/constants/trading_constants.dart';
import 'package:trading_app/core/errors/app_failure.dart';
import 'package:trading_app/core/errors/result.dart';
import 'package:trading_app/features/trading/data/repositories/account_repository_impl.dart';
import 'package:trading_app/features/trading/domain/entities/order_receipt.dart';
import 'package:trading_app/features/trading/domain/entities/order_side.dart';
import 'package:trading_app/features/trading/domain/entities/place_order_request.dart';
import 'package:trading_app/features/watchlist/data/repositories/watchlist_repository_impl.dart';

import '../helpers/fakes.dart';

void main() {
  test(
    'concurrent buys cannot overspend and a failed write changes nothing',
    () async {
      final market = FakeMarketRepository();
      market.setLtp('ITC', 10000);
      final local = MemoryAccountDataSource();
      final accounts = await AccountRepositoryImpl.open(
        local: local,
        market: market,
        clock: ManualClock(DateTime.utc(2026, 1, 1)),
      );
      final results = await Future.wait([
        accounts.placeOrder(
          const PlaceOrderRequest(
            requestId: 'a',
            symbol: 'ITC',
            side: OrderSide.buy,
            quantity: 600,
          ),
        ),
        accounts.placeOrder(
          const PlaceOrderRequest(
            requestId: 'b',
            symbol: 'ITC',
            side: OrderSide.buy,
            quantity: 600,
          ),
        ),
      ]);
      final successes = results.whereType<Success<OrderReceipt>>().toList();
      final failures = results.whereType<Err<OrderReceipt>>().toList();
      expect(successes, hasLength(1));
      expect(failures.single.failure, isA<InsufficientCashFailure>());
      expect(accounts.current.orders, hasLength(1));
      expect(accounts.current.cashPaise, initialCashPaise - 6000000);
      expect(accounts.current.holdingFor('ITC')!.quantity, 600);

      market.setLtp('ITC', 20000);
      final stale = await accounts.placeOrder(
        const PlaceOrderRequest(
          requestId: 'c',
          symbol: 'ITC',
          side: OrderSide.buy,
          quantity: 300,
        ),
      );
      expect(
        (stale as Err<OrderReceipt>).failure,
        isA<InsufficientCashFailure>(),
      );
      expect(accounts.current.cashPaise, initialCashPaise - 6000000);

      local.fail = true;
      market.setLtp('SBIN', 100);
      final failed = await accounts.placeOrder(
        const PlaceOrderRequest(
          requestId: 'd',
          symbol: 'SBIN',
          side: OrderSide.buy,
          quantity: 1,
        ),
      );
      expect((failed as Err<OrderReceipt>).failure, isA<StorageFailure>());
      expect(accounts.current.holdingFor('SBIN'), isNull);
      expect(accounts.current.orders, hasLength(1));
      await accounts.dispose();
      market.dispose();
    },
  );

  test('a storage failure keeps the previous watchlist', () async {
    final local = MemoryWatchlistDataSource();
    final repository = await WatchlistRepositoryImpl.open(
      local: local,
      ids: SequentialIds(),
    );
    local.fail = true;
    final result = await repository.create('Ideas');
    expect((result as Err<void>).failure, isA<StorageFailure>());
    expect(repository.current.lists, isEmpty);
    local.fail = false;
    expect(await repository.create('Ideas'), isA<Success<void>>());
    expect(repository.current.lists.single.name, 'Ideas');
    await repository.dispose();
  });
}
