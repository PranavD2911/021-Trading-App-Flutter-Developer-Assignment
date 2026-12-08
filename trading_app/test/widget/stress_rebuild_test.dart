import 'dart:math';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/app/theme/app_theme.dart';
import 'package:trading_app/core/constants/stock_universe.dart';
import 'package:trading_app/core/errors/result.dart';
import 'package:trading_app/core/widgets/build_tracker.dart';
import 'package:trading_app/features/holdings/presentation/bloc/holdings_bloc.dart';
import 'package:trading_app/features/holdings/presentation/pages/holdings_page.dart';
import 'package:trading_app/features/market/data/repositories/mock_market_repository.dart';
import 'package:trading_app/features/market/domain/entities/market_rate.dart';
import 'package:trading_app/features/market/presentation/bloc/market_bloc.dart';
import 'package:trading_app/features/market/presentation/pages/market_page.dart';
import 'package:trading_app/features/trading/data/repositories/account_repository_impl.dart';
import 'package:trading_app/features/trading/domain/entities/order_receipt.dart';
import 'package:trading_app/features/trading/domain/entities/order_side.dart';
import 'package:trading_app/features/trading/domain/entities/place_order_request.dart';

import '../helpers/fakes.dart';

void main() {
  testWidgets('fifty ticks in one stress second rebuild only the ticked row', (
    tester,
  ) async {
    var setup = true;
    final market = MockMarketRepository(
      random: Random(1),
      forcedDelta: (symbol, price, index) => setup ? _gap(symbol) : 1,
    );
    final accounts = await AccountRepositoryImpl.open(
      local: MemoryAccountDataSource(cashPaise: 100000000),
      market: market,
      clock: ManualClock(DateTime.utc(2026, 12, 8)),
    );
    for (final stock in StockUniverse.stocks) {
      final filled = await accounts.placeOrder(
        PlaceOrderRequest(
          requestId: 'buy-${stock.symbol}',
          symbol: stock.symbol,
          side: OrderSide.buy,
          quantity: 1,
        ),
      );
      expect(filled, isA<Success<OrderReceipt>>());
    }
    for (var step = 0; step < StockUniverse.symbols.length; step++) {
      market.advance();
    }
    setup = false;
    final holdings = HoldingsBloc(market: market, accounts: accounts);
    final marketBloc = MarketBloc(market);
    final builds = <String, int>{};
    addTearDown(() async {
      market.dispose();
      await holdings.close();
      await marketBloc.close();
      await accounts.dispose();
    });
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: MultiBlocProvider(
          providers: [
            BlocProvider.value(value: marketBloc),
            BlocProvider.value(value: holdings),
          ],
          child: BuildTracker(
            onBuild: (key) => builds[key] = (builds[key] ?? 0) + 1,
            child: const HoldingsPage(),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    final baseline = Map<String, int>.from(builds);
    final revision = market.current.revision;
    final ticks = {
      for (final symbol in StockUniverse.symbols)
        symbol: market.ticksFor(symbol),
    };
    market.setRate(MarketRate.stress);
    market.start();
    for (var step = 0; step < 50; step++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(market.current.revision - revision, 50);
    for (final symbol in StockUniverse.symbols) {
      expect(market.ticksFor(symbol) - ticks[symbol]!, 5);
      expect(builds['holding-$symbol'], baseline['holding-$symbol']! + 5);
    }
  });

  testWidgets('market stress ticks every symbol without rebuilding the page', (
    tester,
  ) async {
    final market = MockMarketRepository(
      random: Random(2),
      forcedDelta: (symbol, price, index) => 1,
    );
    final bloc = MarketBloc(market);
    final builds = <String, int>{};
    var pageBuilds = 0;
    addTearDown(() async {
      market.dispose();
      await bloc.close();
    });
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: BlocProvider.value(
          value: bloc,
          child: BuildTracker(
            onBuild: (key) => builds[key] = (builds[key] ?? 0) + 1,
            child: _PageCounter(
              onBuild: () => pageBuilds += 1,
              child: const MarketPage(),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    final pages = pageBuilds;
    final baseline = Map<String, int>.from(builds);
    market.setRate(MarketRate.stress);
    market.start();
    for (var step = 0; step < 50; step++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(market.current.revision, 50);
    expect(pageBuilds, pages);
    for (final symbol in StockUniverse.symbols) {
      expect(market.ticksFor(symbol), 5);
      expect(builds[symbol]! > baseline[symbol]!, isTrue);
      expect(builds[symbol]! - baseline[symbol]!, lessThan(50));
    }
  });
}

int _gap(String symbol) {
  final index = StockUniverse.symbols.indexOf(symbol);
  return 10000 - (index * 1000);
}

class _PageCounter extends StatelessWidget {
  const _PageCounter({required this.onBuild, required this.child});

  final VoidCallback onBuild;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    onBuild();
    return child;
  }
}
