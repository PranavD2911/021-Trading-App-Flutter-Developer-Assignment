import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trading_app/features/market/domain/entities/market_rate.dart';
import 'package:trading_app/features/market/presentation/bloc/market_bloc.dart';

class MarketRateToggle extends StatelessWidget {
  const MarketRateToggle({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocSelector<MarketBloc, MarketState, MarketRate>(
      selector: (state) => state.rate,
      builder: (context, rate) {
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              key: const Key('rate-normal'),
              label: const Text('Normal'),
              selected: rate == MarketRate.normal,
              onSelected: (_) => context.read<MarketBloc>().add(
                const MarketRateChanged(MarketRate.normal),
              ),
            ),
            ChoiceChip(
              key: const Key('rate-stress'),
              label: const Text('Stress'),
              tooltip: 'At least 50 ticks per second',
              selected: rate == MarketRate.stress,
              onSelected: (_) => context.read<MarketBloc>().add(
                const MarketRateChanged(MarketRate.stress),
              ),
            ),
          ],
        );
      },
    );
  }
}

class TickCountLabel extends StatelessWidget {
  const TickCountLabel({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocSelector<MarketBloc, MarketState, int>(
      selector: (state) => state.snapshot.revision,
      builder: (context, revision) {
        return Text(
          'Ticks $revision',
          key: const Key('tick-count'),
          style: Theme.of(context).textTheme.labelLarge,
        );
      },
    );
  }
}
