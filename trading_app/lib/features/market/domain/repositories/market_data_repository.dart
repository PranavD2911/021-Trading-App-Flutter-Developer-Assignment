import 'package:trading_app/features/market/domain/entities/market_rate.dart';
import 'package:trading_app/features/market/domain/entities/market_snapshot.dart';
import 'package:trading_app/features/market/domain/entities/quote.dart';

/// Application-wide price cache. There is one instance for every screen.
abstract interface class MarketDataRepository {
  MarketSnapshot get current;
  MarketRate get rate;
  bool get isRunning;

  Stream<MarketSnapshot> watch();
  Stream<Quote> watchSymbol(String symbol);
  Quote? quoteFor(String symbol);

  void setRate(MarketRate rate);
  void start();
  void pause();
  void resume();
  void dispose();
}
