import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/features/holdings/domain/entities/holdings_sort.dart';
import 'package:trading_app/features/holdings/presentation/bloc/holdings_bloc.dart';
import 'package:trading_app/features/trading/data/repositories/account_repository_impl.dart';
import 'package:trading_app/features/trading/domain/entities/order_side.dart';
import 'package:trading_app/features/trading/domain/entities/place_order_request.dart';

import '../helpers/fakes.dart';

void main() {
  test(
    'rank changes replace the symbol list and keep the other row instance',
    () async {
      final market = FakeMarketRepository();
      market.setLtp('ITC', 50000);
      market.setLtp('TCS', 40000);
      final accounts = await AccountRepositoryImpl.open(
        local: MemoryAccountDataSource(cashPaise: 100000000),
        market: market,
        clock: ManualClock(DateTime.utc(2026, 1, 3)),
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
      addTearDown(() async {
        await bloc.close();
        await accounts.dispose();
        market.dispose();
      });
      await pumpEventQueue();
      expect(bloc.state.symbolOrder, ['ITC', 'TCS']);
      final tcsRow = bloc.state.rows['TCS'];
      final order = bloc.state.symbolOrder;

      market.setLtp('TCS', 90000);
      await pumpEventQueue();
      expect(bloc.state.symbolOrder, ['TCS', 'ITC']);
      expect(identical(bloc.state.symbolOrder, order), isFalse);
      expect(
        bloc.state.rows['TCS']!.pnlPaise,
        greaterThan(bloc.state.rows['ITC']!.pnlPaise!),
      );
      expect(bloc.state.rows['TCS']!.symbol, 'TCS');

      market.setLtp('RELIANCE', market.quoteFor('RELIANCE')!.ltpPaise + 10);
      await pumpEventQueue();
      expect(identical(bloc.state.rows['TCS'], tcsRow), isFalse);
      final stableTcs = bloc.state.rows['TCS'];
      market.setLtp('INFY', market.quoteFor('INFY')!.ltpPaise + 15);
      await pumpEventQueue();
      expect(identical(bloc.state.rows['TCS'], stableTcs), isTrue);
      expect(bloc.state.sort, HoldingsSort.pnlDescending);
      expect(
        bloc.state.summary.pnlPaise,
        bloc.state.rows['TCS']!.pnlPaise! + bloc.state.rows['ITC']!.pnlPaise!,
      );
    },
  );
}
