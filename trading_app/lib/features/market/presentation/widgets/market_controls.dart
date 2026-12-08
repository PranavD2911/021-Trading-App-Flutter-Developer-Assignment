import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trading_app/core/diagnostics/session_probe.dart';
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
              tooltip: '50 ticks per second',
              selected: rate == MarketRate.stress,
              onSelected: (_) => context.read<MarketBloc>().add(
                const MarketRateChanged(MarketRate.stress),
              ),
            ),
            ChoiceChip(
              key: const Key('rate-extreme'),
              label: const Text('Extreme'),
              tooltip: '100 ticks per second',
              selected: rate == MarketRate.extreme,
              onSelected: (_) => context.read<MarketBloc>().add(
                const MarketRateChanged(MarketRate.extreme),
              ),
            ),
          ],
        );
      },
    );
  }
}

class MarketDiagnosticsPanel extends StatefulWidget {
  const MarketDiagnosticsPanel({super.key});

  @override
  State<MarketDiagnosticsPanel> createState() => _MarketDiagnosticsPanelState();
}

class _MarketDiagnosticsPanelState extends State<MarketDiagnosticsPanel> {
  Timer? _refresh;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final probe = SessionProbeScope.maybeOf(context);
    if (probe == null) {
      _refresh?.cancel();
      _refresh = null;
      return;
    }
    _refresh ??= Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _refresh?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final probe = SessionProbeScope.maybeOf(context);
    if (probe == null) {
      return const SizedBox.shrink();
    }
    final perStock = [
      for (final entry in probe.ticksBySymbol.entries)
        '${entry.key} ${entry.value}',
    ].join('  ');
    final rebuildTotal = probe.rebuilds.values.fold<int>(
      0,
      (sum, count) => sum + count,
    );
    String ms(Duration duration) =>
        (duration.inMicroseconds / 1000).toStringAsFixed(1);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: Text(
        'Ticks/s ${probe.ticksInLastSecond}\n'
        'Frames ${probe.frameCount}  janky ${probe.jankyFrames}\n'
        'UI avg ${ms(probe.averageUi)} ms  max ${ms(probe.uiMax)} ms\n'
        'Raster avg ${ms(probe.averageRaster)} ms  max ${ms(probe.rasterMax)} ms\n'
        'Rebuilds $rebuildTotal\n'
        'Per stock $perStock',
        key: const Key('market-diagnostics'),
        style: Theme.of(context).textTheme.bodySmall,
      ),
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
