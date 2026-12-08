import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/app/router/app_router.dart';
import 'package:trading_app/app/theme/app_theme.dart';
import 'package:trading_app/core/constants/stock_universe.dart';
import 'package:trading_app/core/constants/trading_constants.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/widgets/change_text.dart';
import 'package:trading_app/features/holdings/presentation/bloc/holdings_bloc.dart';
import 'package:trading_app/features/market/presentation/bloc/market_bloc.dart';
import 'package:trading_app/features/orders/presentation/bloc/orders_bloc.dart';
import 'package:trading_app/features/trading/data/repositories/account_repository_impl.dart';
import 'package:trading_app/features/trading/presentation/bloc/ticket_bloc.dart';
import 'package:trading_app/features/watchlist/data/repositories/watchlist_repository_impl.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist.dart';
import 'package:trading_app/features/watchlist/presentation/bloc/watchlist_bloc.dart';

import '../helpers/fakes.dart';

void main() {
  testWidgets(
    'picker, membership, reorder, and ticket keep each symbol on its price',
    (tester) async {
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
          child: MaterialApp.router(
            theme: buildAppTheme(),
            routerConfig: router,
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.text('My Watchlist is empty'), findsOneWidget);
      await tester.tap(find.byKey(const Key('add-stock')));
      await _frames(tester);
      final pickerScroll = find.byType(Scrollable).last;
      for (final symbol in StockUniverse.symbols) {
        await tester.scrollUntilVisible(
          find.byKey(Key('pick-$symbol')),
          160,
          scrollable: pickerScroll,
        );
        expect(find.byKey(Key('pick-$symbol')), findsOneWidget);
      }

      await tester.scrollUntilVisible(
        find.byKey(const Key('pick-RELIANCE')),
        -200,
        scrollable: pickerScroll,
      );
      await tester.tap(find.byKey(const Key('pick-RELIANCE')));
      await _frames(tester);
      expect(
        _price(tester, 'RELIANCE'),
        formatInrPaise(StockUniverse.find('RELIANCE')!.referenceClosePaise),
      );

      await tester.tap(find.byKey(const Key('add-stock')));
      await _frames(tester);
      expect(
        tester.widget<ListTile>(find.byKey(const Key('pick-RELIANCE'))).onTap,
        isNull,
      );
      await tester.tap(find.byKey(const Key('pick-TCS')));
      await _frames(tester);
      expect(watchlistBloc.state.active!.symbols, ['RELIANCE', 'TCS']);
      expect(lists.lists.first.symbols, ['RELIANCE', 'TCS']);

      await tester.tap(find.byKey(const Key('create-watchlist')));
      await _frames(tester);
      await tester.enterText(
        find.byKey(const Key('watchlist-name-field')),
        'Ideas',
      );
      await tester.tap(find.byKey(const Key('watchlist-dialog-confirm')));
      await _frames(tester);
      expect(find.text('Ideas is empty'), findsOneWidget);
      await tester.tap(
        find.byKey(const Key('watchlist-chip-$defaultWatchlistId')),
      );
      await _frames(tester);
      expect(find.byKey(const Key('ltp-RELIANCE')), findsOneWidget);
      expect(find.byKey(const Key('ltp-TCS')), findsOneWidget);

      final gesture = await tester.startGesture(
        tester.getCenter(find.byKey(const Key('drag-RELIANCE'))),
      );
      await gesture.moveBy(const Offset(0, 24));
      await tester.pump();
      await gesture.moveBy(const Offset(0, 140));
      await tester.pump();
      market.setLtp('RELIANCE', 146000);
      market.setLtp('TCS', 346000);
      await tester.pump();
      await tester.pump();
      expect(_price(tester, 'RELIANCE'), formatInrPaise(146000));
      expect(_price(tester, 'TCS'), formatInrPaise(346000));
      await gesture.up();
      await _frames(tester);
      expect(watchlistBloc.state.active!.symbols, ['TCS', 'RELIANCE']);
      expect(lists.lists.first.symbols, ['TCS', 'RELIANCE']);
      expect(_price(tester, 'RELIANCE'), formatInrPaise(146000));
      expect(_price(tester, 'TCS'), formatInrPaise(346000));

      await tester.tap(find.byKey(const Key('remove-TCS')));
      await _frames(tester);
      expect(find.byKey(const Key('ltp-TCS')), findsNothing);
      expect(lists.lists.first.symbols, ['RELIANCE']);

      await tester.tap(find.text('RELIANCE'));
      await _frames(tester);
      expect(find.byKey(const Key('quantity-field')), findsOneWidget);
      expect(find.text(formatInrPaise(146000)), findsWidgets);
    },
  );
}

Future<void> _frames(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

String _price(WidgetTester tester, String symbol) {
  final matches = find.byKey(Key('ltp-$symbol')).evaluate();
  expect(matches, isNotEmpty);
  final widget = matches.first.widget;
  expect(widget, isA<NumericText>());
  return (widget as NumericText).text;
}
