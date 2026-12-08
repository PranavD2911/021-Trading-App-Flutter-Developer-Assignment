import 'package:trading_app/core/constants/stock_universe.dart';
import 'package:trading_app/features/market/domain/entities/market_snapshot.dart';
import 'package:trading_app/features/market/domain/entities/quote.dart';

/// Session open: every symbol prints at its fixed reference close.
MarketSnapshot seedMarketSnapshot(DateTime timestamp) {
  final quotes = <String, Quote>{
    for (final stock in StockUniverse.stocks)
      stock.symbol: Quote(
        symbol: stock.symbol,
        ltpPaise: stock.referenceClosePaise,
        referenceClosePaise: stock.referenceClosePaise,
        previousLtpPaise: stock.referenceClosePaise,
        timestamp: timestamp,
        sequence: 0,
      ),
  };
  return MarketSnapshot(quotes: Map.unmodifiable(quotes), revision: 0);
}
