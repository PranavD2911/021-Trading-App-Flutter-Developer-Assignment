import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trading_app/core/constants/trading_constants.dart';
import 'package:trading_app/core/database/app_database.dart';
import 'package:trading_app/core/errors/app_failure.dart';
import 'package:trading_app/core/errors/result.dart';
import 'package:trading_app/features/trading/data/datasources/account_local_data_source.dart';
import 'package:trading_app/features/trading/data/datasources/sqlite_account_data_source.dart';
import 'package:trading_app/features/trading/data/repositories/account_repository_impl.dart';
import 'package:trading_app/features/trading/domain/entities/account_snapshot.dart';
import 'package:trading_app/features/trading/domain/entities/holding.dart';
import 'package:trading_app/features/trading/domain/entities/order_receipt.dart';
import 'package:trading_app/features/trading/domain/entities/order_record.dart';
import 'package:trading_app/features/trading/domain/entities/order_side.dart';
import 'package:trading_app/features/trading/domain/entities/place_order_request.dart';
import 'package:trading_app/features/watchlist/data/datasources/sqlite_watchlist_data_source.dart';
import 'package:trading_app/features/watchlist/data/repositories/watchlist_repository_impl.dart';

import '../helpers/fakes.dart';
import '../helpers/sqlite.dart';

void main() {
  late TempDatabase temp;

  setUp(() async {
    temp = await openTempDatabase();
  });

  tearDown(() async {
    await deleteTempDatabase(temp);
  });

  test('seeds the wallet and default watchlist once', () async {
    final loaded = await SqliteAccountDataSource(temp.database).load();
    expect(loaded.cashPaise, initialCashPaise);
    expect(loaded.holdings, isEmpty);
    expect(loaded.orders, isEmpty);
    final lists = await SqliteWatchlistDataSource(temp.database).load();
    expect(lists.lists.single.name, defaultWatchlistName);
    expect(lists.activeId, defaultWatchlistId);
    final foreignKeys = await temp.database.database.rawQuery(
      'PRAGMA foreign_keys',
    );
    expect(foreignKeys.single.values.single, 1);
  });

  test('watchlist reorder and deletion survive a cold reopen', () async {
    final repository = await WatchlistRepositoryImpl.open(
      local: SqliteWatchlistDataSource(temp.database),
      ids: SequentialIds(),
    );
    expect(await repository.create('  ideas  '), isA<Success<void>>());
    final created = repository.current.active!;
    expect(created.name, 'ideas');
    expect(await repository.create('IDEAS'), isA<Err<void>>());
    await repository.addSymbol(created.id, 'TCS');
    await repository.addSymbol(created.id, 'RELIANCE');
    await repository.addSymbol(created.id, 'INFY');
    await repository.addSymbol(defaultWatchlistId, 'TCS');
    await repository.reorder(id: created.id, oldIndex: 0, newIndex: 2);
    expect(repository.current.active!.symbols, ['RELIANCE', 'INFY', 'TCS']);
    await repository.reorder(id: created.id, oldIndex: 2, newIndex: 0);
    expect(repository.current.active!.symbols, ['TCS', 'RELIANCE', 'INFY']);
    await repository.removeSymbol(created.id, 'RELIANCE');
    expect(
      await repository.rename(created.id, 'my watchlist'),
      isA<Err<void>>(),
    );
    expect(repository.current.active!.name, 'ideas');
    expect(await repository.rename(created.id, '   '), isA<Err<void>>());
    expect(await repository.create(''), isA<Err<void>>());
    expect(
      await repository.rename(created.id, '  notes  '),
      isA<Success<void>>(),
    );
    expect(repository.current.active!.name, 'notes');
    await repository.delete(defaultWatchlistId);

    await repository.dispose();
    await temp.database.close();
    final reopened = await AppDatabase.open(
      factory: databaseFactoryFfiNoIsolate,
      path: temp.path,
    );
    final again = await WatchlistRepositoryImpl.open(
      local: SqliteWatchlistDataSource(reopened),
      ids: SequentialIds(),
    );
    expect(again.current.lists, hasLength(1));
    expect(again.current.lists.single.name, 'notes');
    expect(again.current.lists.single.symbols, ['TCS', 'INFY']);
    expect(
      (await SqliteAccountDataSource(reopened).load()).cashPaise,
      initialCashPaise,
    );
    await again.dispose();
    await reopened.close();
  });

  test('deleting the last watchlist cascades its rows', () async {
    final repository = await WatchlistRepositoryImpl.open(
      local: SqliteWatchlistDataSource(temp.database),
      ids: SequentialIds(),
    );
    await repository.addSymbol(defaultWatchlistId, 'ITC');
    expect(await repository.delete(defaultWatchlistId), isA<Success<void>>());
    expect(repository.current.lists, isEmpty);
    expect(repository.current.activeId, isNull);
    expect(await temp.database.database.query('watchlist_items'), isEmpty);
    await repository.dispose();
  });

  test(
    'a failed order transaction rolls back wallet, holding, and order',
    () async {
      final source = SqliteAccountDataSource(temp.database);
      final before = await source.load();
      final order = OrderRecord(
        id: 'order-1',
        symbol: 'ITC',
        side: OrderSide.buy,
        quantity: 1,
        fillPricePaise: 42010,
        totalPaise: 42010,
        executedAt: DateTime.utc(2026, 12, 8),
        resultingCashPaise: before.cashPaise - 42010,
        seq: 1,
      );
      await expectLater(
        temp.database.database.transaction((txn) async {
          await source.applyTrade(
            txn,
            cashPaise: order.resultingCashPaise,
            upsert: null,
            deleteSymbol: null,
            order: order,
          );
          throw StateError('boom');
        }),
        throwsA(isA<StateError>()),
      );
      final after = await source.load();
      expect(after.cashPaise, before.cashPaise);
      expect(after.holdings, isEmpty);
      expect(after.orders, isEmpty);
    },
  );

  test('execution keeps the captured price and survives reopen', () async {
    final market = FakeMarketRepository();
    market.setLtp('ITC', 42010);
    final accounts = await AccountRepositoryImpl.open(
      local: _PriceBumpSource(
        SqliteAccountDataSource(temp.database),
        () => market.setLtp('ITC', 99999),
      ),
      market: market,
      clock: ManualClock(DateTime.utc(2026, 12, 8, 10)),
    );
    final filled = (await accounts.placeOrder(
      const PlaceOrderRequest(
        requestId: 'order-itc',
        symbol: 'ITC',
        side: OrderSide.buy,
        quantity: 2,
      ),
    )) as Success<OrderReceipt>;
    expect(filled.value.fillPricePaise, 42010);
    expect(filled.value.totalPaise, 84020);
    expect(accounts.current.cashPaise, initialCashPaise - 84020);
    expect(market.quoteFor('ITC')!.ltpPaise, 99999);

    final duplicate = (await accounts.placeOrder(
      const PlaceOrderRequest(
        requestId: 'order-itc',
        symbol: 'ITC',
        side: OrderSide.buy,
        quantity: 2,
      ),
    )) as Success<OrderReceipt>;
    expect(duplicate.value.orderId, 'order-itc');
    expect(accounts.current.orders, hasLength(1));

    final rejected = await accounts.placeOrder(
      const PlaceOrderRequest(
        requestId: 'too-big',
        symbol: 'LT',
        side: OrderSide.buy,
        quantity: 100,
      ),
    );
    expect(
      (rejected as Err<OrderReceipt>).failure,
      isA<InsufficientCashFailure>(),
    );
    expect(accounts.current.orders, hasLength(1));

    await accounts.dispose();
    await temp.database.close();
    final reopened = await AppDatabase.open(
      factory: databaseFactoryFfiNoIsolate,
      path: temp.path,
    );
    final restored = await SqliteAccountDataSource(reopened).load();
    expect(restored.cashPaise, initialCashPaise - 84020);
    expect(restored.holdingFor('ITC')!.quantity, 2);
    expect(restored.holdingFor('ITC')!.costBasisPaise, 84020);
    expect(restored.orders.single.fillPricePaise, 42010);
    expect(restored.orders.where((order) => order.id == 'too-big'), isEmpty);
    await reopened.close();
    market.dispose();
  });
}

class _PriceBumpSource implements AccountLocalDataSource {
  _PriceBumpSource(this._inner, this._onCommit);

  final SqliteAccountDataSource _inner;
  final void Function() _onCommit;

  @override
  Future<AccountSnapshot> load() => _inner.load();

  @override
  Future<OrderRecord?> findOrder(String id) => _inner.findOrder(id);

  @override
  Future<void> commitTrade({
    required int cashPaise,
    required Holding? upsert,
    required String? deleteSymbol,
    required OrderRecord order,
  }) {
    _onCommit();
    return _inner.commitTrade(
      cashPaise: cashPaise,
      upsert: upsert,
      deleteSymbol: deleteSymbol,
      order: order,
    );
  }
}
