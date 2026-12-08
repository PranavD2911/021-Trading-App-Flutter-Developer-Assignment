import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:sqflite/sqflite.dart';
import 'package:trading_app/app/router/app_router.dart';
import 'package:trading_app/core/database/app_database.dart';
import 'package:trading_app/core/util/clock.dart';
import 'package:trading_app/core/util/id_factory.dart';
import 'package:trading_app/features/holdings/presentation/bloc/holdings_bloc.dart';
import 'package:trading_app/features/market/data/repositories/mock_market_repository.dart';
import 'package:trading_app/features/market/domain/repositories/market_data_repository.dart';
import 'package:trading_app/features/market/presentation/bloc/market_bloc.dart';
import 'package:trading_app/features/orders/presentation/bloc/orders_bloc.dart';
import 'package:trading_app/features/trading/data/datasources/sqlite_account_data_source.dart';
import 'package:trading_app/features/trading/data/repositories/account_repository_impl.dart';
import 'package:trading_app/features/trading/domain/repositories/account_repository.dart';
import 'package:trading_app/features/trading/presentation/bloc/ticket_bloc.dart';
import 'package:trading_app/features/watchlist/data/datasources/sqlite_watchlist_data_source.dart';
import 'package:trading_app/features/watchlist/data/repositories/watchlist_repository_impl.dart';
import 'package:trading_app/features/watchlist/domain/repositories/watchlist_repository.dart';
import 'package:trading_app/features/watchlist/presentation/bloc/watchlist_bloc.dart';

final GetIt getIt = GetIt.instance;

Future<void> configureDependencies({
  DatabaseFactory? databaseFactory,
  String? databasePath,
  MarketDataRepository? market,
  Clock? clock,
  IdFactory? ids,
  bool startFeed = true,
}) async {
  await getIt.reset();
  try {
    final resolvedClock = clock ?? const SystemClock();
    final resolvedIds = ids ?? TimeIdFactory(resolvedClock);
    final database = await AppDatabase.open(
      factory: databaseFactory,
      path: databasePath,
    );
    getIt.registerSingleton<AppDatabase>(database, dispose: (db) => db.close());

    final marketRepository =
        market ?? MockMarketRepository(clock: resolvedClock);
    getIt.registerSingleton<MarketDataRepository>(
      marketRepository,
      dispose: (repository) => repository.dispose(),
    );

    final watchlists = await WatchlistRepositoryImpl.open(
      local: SqliteWatchlistDataSource(database),
      ids: resolvedIds,
    );
    getIt.registerSingleton<WatchlistRepository>(
      watchlists,
      dispose: (repository) => repository.dispose(),
    );

    final accounts = await AccountRepositoryImpl.open(
      local: SqliteAccountDataSource(database),
      market: marketRepository,
      clock: resolvedClock,
    );
    getIt.registerSingleton<AccountRepository>(
      accounts,
      dispose: (repository) => repository.dispose(),
    );
    getIt.registerSingleton<IdFactory>(resolvedIds);

    getIt.registerSingleton<MarketBloc>(
      MarketBloc(marketRepository),
      dispose: (bloc) => bloc.close(),
    );
    getIt.registerSingleton<WatchlistBloc>(
      WatchlistBloc(watchlists),
      dispose: (bloc) => bloc.close(),
    );
    getIt.registerSingleton<HoldingsBloc>(
      HoldingsBloc(market: marketRepository, accounts: accounts),
      dispose: (bloc) => bloc.close(),
    );
    getIt.registerSingleton<OrdersBloc>(
      OrdersBloc(accounts),
      dispose: (bloc) => bloc.close(),
    );
    getIt.registerSingleton<GoRouter>(
      createAppRouter(
        createTicketBloc: (symbol) => TicketBloc(
          symbol: symbol,
          market: marketRepository,
          accounts: accounts,
          ids: resolvedIds,
        ),
      ),
    );

    if (startFeed) {
      marketRepository.start();
    }
  } catch (_) {
    await getIt.reset();
    rethrow;
  }
}
