import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/constants/trading_constants.dart';
import 'package:trading_app/features/trading/data/repositories/account_repository_impl.dart';
import 'package:trading_app/features/trading/domain/entities/order_side.dart';
import 'package:trading_app/features/trading/domain/repositories/account_repository.dart';
import 'package:trading_app/features/trading/presentation/bloc/ticket_bloc.dart';

import '../helpers/fakes.dart';

void main() {
  late FakeMarketRepository market;
  late AccountRepository accounts;

  setUp(() async {
    market = FakeMarketRepository();
    accounts = await AccountRepositoryImpl.open(
      local: MemoryAccountDataSource(),
      market: market,
      clock: ManualClock(DateTime.utc(2026, 1, 2)),
    );
  });

  tearDown(() async {
    await accounts.dispose();
    market.dispose();
  });

  blocTest<TicketBloc, TicketState>(
    'a tick updates the price and keeps the typed quantity',
    build: () => TicketBloc(
      symbol: 'RELIANCE',
      market: market,
      accounts: accounts,
      ids: SequentialIds(),
    ),
    act: (bloc) async {
      bloc.add(const TicketQuantityChanged('2'));
      await pumpEventQueue();
      market.setLtp('RELIANCE', 146000);
      await pumpEventQueue();
    },
    verify: (bloc) {
      expect(bloc.state.quantityText, '2');
      expect(bloc.state.quote!.ltpPaise, 146000);
      expect(bloc.state.projectedPaise, 292000);
    },
  );

  blocTest<TicketBloc, TicketState>(
    'rejects a fractional quantity without placing an order',
    build: () => TicketBloc(
      symbol: 'ITC',
      market: market,
      accounts: accounts,
      ids: SequentialIds(),
    ),
    act: (bloc) => bloc
      ..add(const TicketQuantityChanged('1.5'))
      ..add(const TicketSubmitted()),
    verify: (bloc) {
      expect(bloc.state.phase, TicketPhase.editing);
      expect(bloc.state.message, contains('whole number'));
      expect(accounts.current.orders, isEmpty);
      expect(accounts.current.cashPaise, initialCashPaise);
    },
  );

  blocTest<TicketBloc, TicketState>(
    'revalidates a buy when the live price rises past the cash balance',
    build: () => TicketBloc(
      symbol: 'LT',
      market: market,
      accounts: accounts,
      ids: SequentialIds(),
    ),
    act: (bloc) async {
      bloc.add(const TicketQuantityChanged('30'));
      await pumpEventQueue();
      market.setLtp('LT', 400000);
      await pumpEventQueue();
      bloc.add(const TicketSubmitted());
      await pumpEventQueue();
    },
    verify: (bloc) {
      expect(bloc.state.phase, TicketPhase.editing);
      expect(bloc.state.message, contains('Not enough cash'));
      expect(bloc.state.quantityText, '30');
      expect(accounts.current.orders, isEmpty);
    },
  );

  blocTest<TicketBloc, TicketState>(
    'buys at the repository price and ignores a second submit',
    build: () => TicketBloc(
      symbol: 'SBIN',
      market: market,
      accounts: accounts,
      ids: SequentialIds(),
    ),
    act: (bloc) async {
      market.setLtp('SBIN', 81000);
      bloc
        ..add(const TicketQuantityChanged('2'))
        ..add(const TicketSubmitted())
        ..add(const TicketSubmitted());
      await pumpEventQueue();
    },
    verify: (bloc) {
      expect(bloc.state.phase, TicketPhase.filled);
      expect(bloc.state.receipt!.fillPricePaise, 81000);
      expect(bloc.state.receipt!.totalPaise, 162000);
      expect(accounts.current.orders, hasLength(1));
      expect(accounts.current.holdingFor('SBIN')!.quantity, 2);
    },
  );

  blocTest<TicketBloc, TicketState>(
    'sell side changes without clearing quantity',
    build: () => TicketBloc(
      symbol: 'ITC',
      market: market,
      accounts: accounts,
      ids: SequentialIds(),
    ),
    act: (bloc) => bloc
      ..add(const TicketQuantityChanged('4'))
      ..add(const TicketSideChanged(OrderSide.sell)),
    verify: (bloc) {
      expect(bloc.state.side, OrderSide.sell);
      expect(bloc.state.quantityText, '4');
      expect(bloc.state.validationMessage, contains('Not enough shares'));
    },
  );
}
