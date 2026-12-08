import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:trading_app/core/widgets/quote_flash_row.dart';
import 'package:trading_app/features/market/domain/entities/quote.dart';
import 'package:trading_app/features/market/presentation/bloc/market_bloc.dart';

class MarketQuoteRow extends StatelessWidget {
  const MarketQuoteRow({required this.symbol, super.key});

  final String symbol;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<MarketBloc, MarketState, Quote?>(
      selector: (state) => state.snapshot.quoteFor(symbol),
      builder: (context, quote) {
        if (quote == null) {
          return ListTile(
            title: Text(symbol),
            subtitle: const Text('Live price is unavailable'),
          );
        }
        return QuoteFlashRow(
          key: ValueKey('quote-$symbol'),
          quote: quote,
          onTap: () => context.push('/ticket/$symbol'),
        );
      },
    );
  }
}
