import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/widgets/build_tracker.dart';
import 'package:trading_app/core/widgets/empty_state.dart';
import 'package:trading_app/core/widgets/simulated_banner.dart';
import 'package:trading_app/features/holdings/domain/entities/holding_row_view.dart';
import 'package:trading_app/features/holdings/domain/entities/holdings_sort.dart';
import 'package:trading_app/features/holdings/presentation/bloc/holdings_bloc.dart';

class HoldingsPage extends StatelessWidget {
  const HoldingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Holdings')),
      body: const Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SimulatedTradingBanner(),
          HoldingsSummaryCard(),
          _SortControl(),
          Expanded(child: _HoldingsBody()),
        ],
      ),
    );
  }
}

class HoldingsSummaryCard extends StatelessWidget {
  const HoldingsSummaryCard({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocSelector<HoldingsBloc, HoldingsState, HoldingsSummary>(
      selector: (state) => state.summary,
      builder: (context, summary) {
        return Card(
          margin: const EdgeInsets.fromLTRB(12, 12, 12, 4),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Wrap(
              spacing: 16,
              runSpacing: 8,
              children: [
                _Metric(
                  label: 'Invested',
                  value: formatInrPaise(summary.investedPaise),
                  valueKey: const Key('summary-invested'),
                ),
                _Metric(
                  label: 'Current',
                  value: summary.currentValuePaise == null
                      ? '—'
                      : formatInrPaise(summary.currentValuePaise!),
                  valueKey: const Key('summary-value'),
                ),
                _Metric(
                  label: 'P&L',
                  value: summary.pnlPaise == null
                      ? '—'
                      : formatInrPaise(summary.pnlPaise!, signed: true),
                  valueKey: const Key('summary-pnl'),
                ),
                _Metric(
                  label: 'P&L %',
                  value: formatSignedPercent(summary.pnlHundredths),
                  valueKey: const Key('summary-pnl-percent'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.label,
    required this.value,
    required this.valueKey,
  });

  final String label;
  final String value;
  final Key valueKey;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelMedium),
        const SizedBox(height: 2),
        Text(
          value,
          key: valueKey,
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ],
    );
  }
}

class _SortControl extends StatelessWidget {
  const _SortControl();

  @override
  Widget build(BuildContext context) {
    return BlocSelector<HoldingsBloc, HoldingsState, HoldingsSort>(
      selector: (state) => state.sort,
      builder: (context, sort) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: DropdownButton<HoldingsSort>(
            key: const Key('holdings-sort'),
            isExpanded: true,
            value: sort,
            items: [
              for (final option in HoldingsSort.values)
                DropdownMenuItem(value: option, child: Text(option.label)),
            ],
            onChanged: (value) {
              if (value == null) {
                return;
              }
              context.read<HoldingsBloc>().add(HoldingsSortChanged(value));
            },
          ),
        );
      },
    );
  }
}

class _HoldingsBody extends StatelessWidget {
  const _HoldingsBody();

  @override
  Widget build(BuildContext context) {
    return BlocSelector<HoldingsBloc, HoldingsState, List<String>>(
      selector: (state) => state.symbolOrder,
      builder: (context, symbols) {
        if (symbols.isEmpty) {
          return const EmptyState(
            key: Key('holdings-empty'),
            icon: Icons.account_balance_wallet_outlined,
            title: 'No holdings',
            message: 'Buy shares from the market or a watchlist.',
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.only(bottom: 12),
          itemCount: symbols.length,
          itemBuilder: (context, index) {
            final symbol = symbols[index];
            return HoldingRowTile(key: ValueKey(symbol), symbol: symbol);
          },
        );
      },
    );
  }
}

class HoldingRowTile extends StatelessWidget {
  const HoldingRowTile({required this.symbol, super.key});

  final String symbol;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<HoldingsBloc, HoldingsState, HoldingRowView?>(
      selector: (state) => state.rows[symbol],
      builder: (context, row) {
        if (row == null) {
          return const SizedBox.shrink();
        }
        BuildTracker.report(context, 'holding-${row.symbol}');
        return Card(
          margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          child: InkWell(
            key: Key('holding-row-${row.symbol}'),
            onTap: () => context.push('/ticket/${row.symbol}'),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          row.symbol,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      Text('Qty ${row.quantity}'),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 16,
                    runSpacing: 6,
                    children: [
                      _Line('Avg', formatInrPaise(row.averageCostPaise)),
                      _Line(
                        'LTP',
                        row.ltpPaise == null
                            ? '—'
                            : formatInrPaise(row.ltpPaise!),
                      ),
                      _Line(
                        'Value',
                        row.currentValuePaise == null
                            ? '—'
                            : formatInrPaise(row.currentValuePaise!),
                      ),
                      _Line(
                        'P&L',
                        row.pnlPaise == null
                            ? '—'
                            : formatInrPaise(row.pnlPaise!, signed: true),
                      ),
                      _Line('P&L %', formatSignedPercent(row.pnlHundredths)),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Text('$label $value');
  }
}
