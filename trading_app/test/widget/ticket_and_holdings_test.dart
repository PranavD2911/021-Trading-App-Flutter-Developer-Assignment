import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/app/theme/app_theme.dart';
import 'package:trading_app/core/constants/trading_constants.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/widgets/build_tracker.dart';
import 'package:trading_app/features/holdings/presentation/bloc/holdings_bloc.dart';
import 'package:trading_app/features/holdings/presentation/pages/holdings_page.dart';
import 'package:trading_app/features/market/presentation/bloc/market_bloc.dart';
import 'package:trading_app/features/trading/data/repositories/account_repository_impl.dart';
import 'package:trading_app/features/trading/domain/entities/order_receipt.dart';
import 'package:trading_app/features/trading/domain/entities/order_side.dart';
import 'package:trading_app/features/trading/domain/entities/place_order_request.dart';
import 'package:trading_app/features/trading/presentation/bloc/ticket_bloc.dart';
import 'package:trading_app/features/trading/presentation/pages/confirmation_page.dart';
import 'package:trading_app/features/trading/presentation/pages/ticket_page.dart';

import '../helpers/fakes.dart';

void main() {
  testWidgets('ticket keeps input across ticks and rejects a blank quantity', (
    tester,
  ) async {
    final market = FakeMarketRepository();
    final accounts = await AccountRepositoryImpl.open(
      local: MemoryAccountDataSource(),
      market: market,
      clock: ManualClock(DateTime.utc(2026, 1, 4)),
    );
    final bloc = TicketBloc(
      symbol: 'INFY',
      market: market,
      accounts: accounts,
      ids: SequentialIds(),
    );
    addTearDown(() async {
      await bloc.close();
      await accounts.dispose();
      market.dispose();
    });
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.4)),
          child: BlocProvider.value(value: bloc, child: const TicketPage()),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('Enter a quantity'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const Key('submit-order')),
      80,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('submit-order')))
          .onPressed,
      isNull,
    );

    await tester.enterText(find.byKey(const Key('quantity-field')), '3');
    await tester.pump();
    final before = market.quoteFor('INFY')!.ltpPaise;
    market.setLtp('INFY', before + 25);
    await tester.pump();
    await tester.pump();
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('quantity-field')))
          .controller!
          .text,
      '3',
    );
    await tester.scrollUntilVisible(
      find.byKey(const Key('ticket-ltp')),
      -120,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text(formatInrPaise(before + 25)), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const Key('projected-value')),
      -80,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      tester.widget<Text>(find.byKey(const Key('projected-value'))).data,
      formatInrPaise((before + 25) * 3),
    );
    expect(
      tester.widget<Text>(find.byKey(const Key('available-cash'))).data,
      formatInrPaise(initialCashPaise),
    );
    expect(
      tester.widget<Text>(find.byKey(const Key('held-quantity'))).data,
      '0',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('quantity field rejects invalid text instead of rewriting it', (
    tester,
  ) async {
    final market = FakeMarketRepository();
    final accounts = await AccountRepositoryImpl.open(
      local: MemoryAccountDataSource(),
      market: market,
      clock: ManualClock(DateTime.utc(2026, 1, 4)),
    );
    final bloc = TicketBloc(
      symbol: 'INFY',
      market: market,
      accounts: accounts,
      ids: SequentialIds(),
    );
    addTearDown(() async {
      await bloc.close();
      await accounts.dispose();
      market.dispose();
    });
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: BlocProvider.value(value: bloc, child: const TicketPage()),
      ),
    );
    await tester.pump();

    Future<void> expectRejected(String typed, String error) async {
      await tester.enterText(find.byKey(const Key('quantity-field')), typed);
      await tester.pump();
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('quantity-field')))
            .controller!
            .text,
        typed,
      );
      expect(find.text(error), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('submit-order')))
            .onPressed,
        isNull,
      );
      expect(accounts.current.orders, isEmpty);
      expect(accounts.current.cashPaise, initialCashPaise);
    }

    await expectRejected('-5', 'Enter a whole number of shares');
    await expectRejected('1.5', 'Enter a whole number of shares');
    await expectRejected('0', 'Quantity must be at least 1');
    await expectRejected('abc', 'Enter a whole number of shares');
    await expectRejected('12a', 'Enter a whole number of shares');

    await tester.enterText(find.byKey(const Key('quantity-field')), '5');
    await tester.pump();
    expect(find.text('Enter a whole number of shares'), findsNothing);
    expect(find.text('Quantity must be at least 1'), findsNothing);
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('submit-order')))
          .onPressed,
      isNotNull,
    );
  });

  testWidgets('confirmation ignores a later price', (tester) async {
    final market = FakeMarketRepository();
    final bloc = MarketBloc(market);
    addTearDown(() async {
      await bloc.close();
      market.dispose();
    });
    final receipt = OrderReceipt(
      orderId: 'order-1',
      symbol: 'LT',
      side: OrderSide.buy,
      quantity: 2,
      fillPricePaise: 360050,
      totalPaise: 720100,
      remainingCashPaise: 9279900,
      executedAt: DateTime.utc(2026, 12, 8, 9, 30),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: BlocProvider.value(
          value: bloc,
          child: ConfirmationPage(receipt: receipt),
        ),
      ),
    );
    await tester.pump();
    expect(find.byKey(const Key('confirm-price')), findsOneWidget);
    expect(find.text(formatInrPaise(360050)), findsOneWidget);
    market.setLtp('LT', 370000);
    await tester.pump();
    expect(find.text(formatInrPaise(360050)), findsOneWidget);
    expect(find.text(formatInrPaise(370000)), findsNothing);
    expect(
      find.text('This receipt does not change when prices move.'),
      findsOneWidget,
    );
  });

  testWidgets('holdings reorder by P&L without rebuilding the stable row', (
    tester,
  ) async {
    final market = FakeMarketRepository();
    market.setLtp('ITC', 50000);
    market.setLtp('TCS', 40000);
    final accounts = await AccountRepositoryImpl.open(
      local: MemoryAccountDataSource(cashPaise: 100000000),
      market: market,
      clock: ManualClock(DateTime.utc(2026, 1, 5)),
    );
    await accounts.placeOrder(
      const PlaceOrderRequest(
        requestId: 'itc',
        symbol: 'ITC',
        side: OrderSide.buy,
        quantity: 1,
      ),
    );
    await accounts.placeOrder(
      const PlaceOrderRequest(
        requestId: 'tcs',
        symbol: 'TCS',
        side: OrderSide.buy,
        quantity: 1,
      ),
    );
    final bloc = HoldingsBloc(market: market, accounts: accounts);
    final builds = <String, int>{};
    addTearDown(() async {
      await bloc.close();
      await accounts.dispose();
      market.dispose();
    });
    tester.view.physicalSize = const Size(400, 1200);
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
            child: const HoldingsPage(),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byKey(const Key('holdings-empty')), findsNothing);
    expect(find.text('₹0.00'), findsWidgets);
    final tcsBuilds = builds['holding-TCS'];
    final itcBuilds = builds['holding-ITC'];
    market.setLtp('ITC', 80000);
    await tester.pump();
    await tester.pump();
    expect(builds['holding-ITC'], greaterThan(itcBuilds!));
    expect(builds['holding-TCS'], tcsBuilds);
    expect(find.text('ITC'), findsOneWidget);
    expect(find.text('TCS'), findsOneWidget);
    expect(find.text('Qty 1'), findsNWidgets(2));
    expect(find.text('LTP ${formatInrPaise(80000)}'), findsOneWidget);
    expect(find.text('LTP ${formatInrPaise(40000)}'), findsOneWidget);
    expect(find.text('Value ${formatInrPaise(80000)}'), findsOneWidget);
    expect(find.text('Value ${formatInrPaise(40000)}'), findsOneWidget);
    expect(find.text('Avg ${formatInrPaise(50000)}'), findsOneWidget);
    expect(find.text('Avg ${formatInrPaise(40000)}'), findsOneWidget);
    expect(
      find.text('P&L ${formatInrPaise(30000, signed: true)}'),
      findsOneWidget,
    );
    expect(find.text('P&L ${formatInrPaise(0, signed: true)}'), findsOneWidget);
    expect(find.text('P&L % ${formatSignedPercent(6000)}'), findsOneWidget);
    expect(find.text('P&L % ${formatSignedPercent(0)}'), findsOneWidget);

    await tester.tap(find.byKey(const Key('holdings-sort')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sort: Symbol A to Z').last);
    await tester.pumpAndSettle();
    expect(bloc.state.symbolOrder, ['ITC', 'TCS']);
  });
}
