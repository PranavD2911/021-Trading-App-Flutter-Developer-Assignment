import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/features/market/domain/entities/market_rate.dart';
import 'package:trading_app/features/market/presentation/bloc/market_bloc.dart';

import '../helpers/fakes.dart';

void main() {
  test('keeps untouched quote instances when one symbol ticks', () async {
    final market = FakeMarketRepository();
    final bloc = MarketBloc(market);
    addTearDown(() async {
      await bloc.close();
      market.dispose();
    });
    await pumpEventQueue();
    final tcs = bloc.state.snapshot.quoteFor('TCS');
    market.setLtp('RELIANCE', 145100);
    await pumpEventQueue();
    expect(bloc.state.snapshot.revision, 1);
    expect(bloc.state.snapshot.quoteFor('RELIANCE')!.ltpPaise, 145100);
    expect(identical(bloc.state.snapshot.quoteFor('TCS'), tcs), isTrue);
  });

  blocTest<MarketBloc, MarketState>(
    'rate change updates state without replacing the snapshot',
    build: () => MarketBloc(FakeMarketRepository()),
    act: (bloc) => bloc.add(const MarketRateChanged(MarketRate.stress)),
    expect: () => [
      isA<MarketState>().having(
        (state) => state.rate,
        'rate',
        MarketRate.stress,
      ),
    ],
  );
}
