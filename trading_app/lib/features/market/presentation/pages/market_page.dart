import 'package:material_ui/material_ui.dart';
import 'package:trading_app/core/constants/stock_universe.dart';
import 'package:trading_app/core/widgets/simulated_banner.dart';
import 'package:trading_app/features/market/presentation/widgets/market_controls.dart';
import 'package:trading_app/features/market/presentation/widgets/market_quote_row.dart';

class MarketPage extends StatelessWidget {
  const MarketPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Market')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SimulatedTradingBanner(),
          const Padding(
            padding: EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: Text(
              'Flash follows the last tick. Change compares the session open.',
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [TickCountLabel(), MarketRateToggle()],
            ),
          ),
          const MarketDiagnosticsPanel(),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 12),
            child: _Header(),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView.separated(
              itemCount: StockUniverse.symbols.length,
              separatorBuilder: (context, index) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final symbol = StockUniverse.symbols[index];
                return MarketQuoteRow(
                  key: ValueKey('market-row-$symbol'),
                  symbol: symbol,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelMedium;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(flex: 4, child: Text('Symbol', style: style)),
          Expanded(
            flex: 3,
            child: Text('LTP', style: style, textAlign: TextAlign.right),
          ),
          Expanded(
            flex: 3,
            child: Text('Change', style: style, textAlign: TextAlign.right),
          ),
          Expanded(
            flex: 3,
            child: Text('Change %', style: style, textAlign: TextAlign.right),
          ),
        ],
      ),
    );
  }
}
