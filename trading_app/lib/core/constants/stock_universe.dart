import 'package:equatable/equatable.dart';

/// One of the ten assignment symbols and its fixed session reference close.
class StockDefinition extends Equatable {
  const StockDefinition({
    required this.symbol,
    required this.referenceClosePaise,
  });

  final String symbol;
  final int referenceClosePaise;

  @override
  List<Object?> get props => [symbol, referenceClosePaise];
}

/// The only symbols the app can show, watch, or trade.
class StockUniverse {
  const StockUniverse._();

  static const List<StockDefinition> stocks = <StockDefinition>[
    StockDefinition(symbol: 'RELIANCE', referenceClosePaise: 145050),
    StockDefinition(symbol: 'TCS', referenceClosePaise: 345025),
    StockDefinition(symbol: 'INFY', referenceClosePaise: 152075),
    StockDefinition(symbol: 'HDFCBANK', referenceClosePaise: 170050),
    StockDefinition(symbol: 'ICICIBANK', referenceClosePaise: 125025),
    StockDefinition(symbol: 'SBIN', referenceClosePaise: 81040),
    StockDefinition(symbol: 'ITC', referenceClosePaise: 42010),
    StockDefinition(symbol: 'LT', referenceClosePaise: 360050),
    StockDefinition(symbol: 'BHARTIARTL', referenceClosePaise: 165075),
    StockDefinition(symbol: 'AXISBANK', referenceClosePaise: 112030),
  ];

  static final List<String> symbols = List<String>.unmodifiable(
    stocks.map((stock) => stock.symbol),
  );

  static bool contains(String symbol) {
    return find(symbol) != null;
  }

  static StockDefinition? find(String symbol) {
    for (final stock in stocks) {
      if (stock.symbol == symbol) {
        return stock;
      }
    }
    return null;
  }
}
