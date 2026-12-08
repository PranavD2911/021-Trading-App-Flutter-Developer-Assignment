import 'dart:math';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/app/market_lifecycle.dart';
import 'package:trading_app/app/router/app_router.dart';
import 'package:trading_app/app/theme/app_theme.dart';
import 'package:trading_app/core/constants/trading_constants.dart';
import 'package:trading_app/core/diagnostics/session_probe.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/widgets/change_text.dart';
import 'package:trading_app/features/holdings/presentation/bloc/holdings_bloc.dart';
import 'package:trading_app/features/market/data/repositories/mock_market_repository.dart';
import 'package:trading_app/features/market/presentation/bloc/market_bloc.dart';
import 'package:trading_app/features/orders/presentation/bloc/orders_bloc.dart';
import 'package:trading_app/features/trading/data/repositories/account_repository_impl.dart';
import 'package:trading_app/features/trading/domain/entities/order_side.dart';
import 'package:trading_app/features/trading/domain/entities/place_order_request.dart';
import 'package:trading_app/features/trading/presentation/bloc/ticket_bloc.dart';
import 'package:trading_app/features/watchlist/data/repositories/watchlist_repository_impl.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist.dart';
import 'package:trading_app/features/watchlist/presentation/bloc/watchlist_bloc.dart';

import '../helpers/fakes.dart';

void main() {
  testWidgets('watchlist, market, holdings, and ticket share one quote', (
    tester,
  ) async {
    final market = FakeMarketRepository();
    final ids = SequentialIds();
    final lists = MemoryWatchlistDataSource()
      ..lists.add(
        const Watchlist(
          id: defaultWatchlistId,
          name: defaultWatchlistName,
          symbols: <String>[],
        ),
      )
      ..activeId = defaultWatchlistId;
    final watchlists = await WatchlistRepositoryImpl.open(
      local: lists,
      ids: ids,
    );
    final accounts = await AccountRepositoryImpl.open(
      local: MemoryAccountDataSource(),
      market: market,
      clock: ManualClock(DateTime.utc(2026, 12, 8)),
    );
    await watchlists.addSymbol(defaultWatchlistId, 'RELIANCE');
    await accounts.placeOrder(
      const PlaceOrderRequest(
        requestId: 'buy-reliance',
        symbol: 'RELIANCE',
        side: OrderSide.buy,
        quantity: 1,
      ),
    );
    final marketBloc = MarketBloc(market);
    final watchlistBloc = WatchlistBloc(watchlists);
    final holdingsBloc = HoldingsBloc(market: market, accounts: accounts);
    final ordersBloc = OrdersBloc(accounts);
    addTearDown(() async {
      await marketBloc.close();
      await watchlistBloc.close();
      await holdingsBloc.close();
      await ordersBloc.close();
      await watchlists.dispose();
      await accounts.dispose();
      market.dispose();
    });
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final router = createAppRouter(
      createTicketBloc: (symbol) => TicketBloc(
        symbol: symbol,
        market: market,
        accounts: accounts,
        ids: ids,
      ),
    );
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: marketBloc),
          BlocProvider.value(value: watchlistBloc),
          BlocProvider.value(value: holdingsBloc),
          BlocProvider.value(value: ordersBloc),
        ],
        child: MaterialApp.router(theme: buildAppTheme(), routerConfig: router),
      ),
    );
    await tester.pump();
    await tester.pump();

    market.setLtp('RELIANCE', 146500);
    await tester.pump();
    await tester.pump();
    expect(_prices(tester, 'RELIANCE'), [formatInrPaise(146500)]);

    await tester.tap(find.byIcon(Icons.show_chart_outlined));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(_prices(tester, 'RELIANCE'), [formatInrPaise(146500)]);
    expect(_prices(tester, 'RELIANCE', includeOffstage: true), [
      formatInrPaise(146500),
      formatInrPaise(146500),
    ]);

    market.setLtp('RELIANCE', 147000);
    await tester.pump();
    await tester.pump();
    expect(_prices(tester, 'RELIANCE'), everyElement(formatInrPaise(147000)));

    await tester.tap(find.byIcon(Icons.account_balance_wallet_outlined));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('LTP ${formatInrPaise(147000)}'), findsOneWidget);

    await tester.tap(find.byKey(const Key('holding-row-RELIANCE')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      tester.widget<Text>(find.byKey(const Key('ticket-ltp'))).data,
      formatInrPaise(147000),
    );
    expect(market.current.revision, holdingsBloc.state.marketRevision);

    router.pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    market.setLtp('RELIANCE', 148000);
    await tester.pump();
    await tester.pump();
    router.go('/market');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final visible = _prices(tester, 'RELIANCE');
    expect(visible, isNotEmpty);
    expect(visible, everyElement(formatInrPaise(148000)));
    final includingHidden = _prices(tester, 'RELIANCE', includeOffstage: true);
    expect(includingHidden.length, greaterThan(1));
    expect(includingHidden, everyElement(formatInrPaise(148000)));
    expect(find.text(formatInrPaise(147000)), findsNothing);
  });

  testWidgets('background and resume keep a single timer', (tester) async {
    final repo = MockMarketRepository(random: Random(1));
    addTearDown(repo.dispose);
    repo.start();
    expect(repo.isRunning, isTrue);
    await tester.pumpWidget(
      MarketLifecycleBinder(repository: repo, child: const SizedBox.shrink()),
    );
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    expect(repo.isRunning, isFalse);
    final paused = repo.current.revision;
    await tester.pump(const Duration(milliseconds: 500));
    expect(repo.current.revision, paused);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(repo.isRunning, isTrue);
    repo.resume();
    await tester.pump(const Duration(milliseconds: 100));
    expect(repo.current.revision, paused + 1);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    expect(repo.isRunning, isFalse);
  });

  test('a closed ticket bloc does not receive later quotes', () async {
    final market = FakeMarketRepository();
    final accounts = await AccountRepositoryImpl.open(
      local: MemoryAccountDataSource(),
      market: market,
      clock: ManualClock(DateTime.utc(2026, 12, 8)),
    );
    final bloc = TicketBloc(
      symbol: 'INFY',
      market: market,
      accounts: accounts,
      ids: SequentialIds(),
    );
    await Future<void>.delayed(Duration.zero);
    final seen = bloc.state.quote!.ltpPaise;
    await bloc.close();
    market.setLtp('INFY', seen + 500);
    expect(bloc.isClosed, isTrue);
    expect(bloc.state.quote!.ltpPaise, seen);
    await accounts.dispose();
    market.dispose();
  });

  test('probe counts the symbol that changed', () async {
    final market = FakeMarketRepository();
    final probe = SessionProbe(market);
    addTearDown(probe.dispose);
    market.setLtp('ITC', 43000);
    expect(probe.ticksBySymbol['ITC'], 1);
    expect(probe.ticksBySymbol.containsKey('TCS'), isFalse);
    expect(probe.ticksInLastSecond, 1);
    market.dispose();
  });
}

List<String> _prices(
  WidgetTester tester,
  String symbol, {
  bool includeOffstage = false,
}) {
  return [
    for (final element
        in find
            .byKey(Key('ltp-$symbol'), skipOffstage: !includeOffstage)
            .evaluate())
      (element.widget as NumericText).text,
  ];
}
