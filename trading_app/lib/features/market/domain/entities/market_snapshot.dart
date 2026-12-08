import 'package:equatable/equatable.dart';
import 'package:trading_app/features/market/domain/entities/quote.dart';

class MarketSnapshot extends Equatable {
  const MarketSnapshot({required this.quotes, required this.revision});

  final Map<String, Quote> quotes;
  final int revision;

  Quote? quoteFor(String symbol) => quotes[symbol];

  @override
  List<Object?> get props => [revision, quotes];
}
