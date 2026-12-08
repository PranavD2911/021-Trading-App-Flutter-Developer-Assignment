import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/features/holdings/domain/entities/holdings_sort.dart';
import 'package:trading_app/features/holdings/domain/services/holdings_projector.dart';
import 'package:trading_app/features/market/domain/entities/market_snapshot.dart';
import 'package:trading_app/features/market/domain/entities/quote.dart';
import 'package:trading_app/features/market/domain/services/seed_snapshot.dart';
import 'package:trading_app/features/trading/domain/entities/account_snapshot.dart';
import 'package:trading_app/features/trading/domain/entities/holding.dart';

void main() {
  test('empty portfolio is zero and does not divide by zero', () {
    final projection = projectHoldings(
      account: AccountSnapshot.initial,
      market: seedMarketSnapshot(DateTime.utc(2026, 1, 1)),
      sort: HoldingsSort.pnlDescending,
    );
    expect(projection.rows, isEmpty);
    expect(projection.summary.investedPaise, 0);
    expect(projection.summary.currentValuePaise, 0);
    expect(projection.summary.pnlPaise, 0);
    expect(projection.summary.pnlHundredths, isNull);
    expect(formatSignedPercent(projection.summary.pnlHundredths), '—');
  });

  test('aggregate P&L is weighted by invested capital and excludes cash', () {
    final market = _market({'AAA': 15000, 'BBB': 20000});
    final account = AccountSnapshot(
      cashPaise: 999,
      holdings: {
        'HDFCBANK': const Holding(
          symbol: 'HDFCBANK',
          quantity: 1,
          costBasisPaise: 10000,
        ),
        'INFY': const Holding(
          symbol: 'INFY',
          quantity: 1,
          costBasisPaise: 30000,
        ),
      },
      orders: const [],
      revision: 3,
    );
    final quotes = Map<String, Quote>.from(
      seedMarketSnapshot(DateTime.utc(2026, 1, 1)).quotes,
    );
    quotes['HDFCBANK'] = quotes['HDFCBANK']!.copyForTest(15000);
    quotes['INFY'] = quotes['INFY']!.copyForTest(20000);
    final projection = projectHoldings(
      account: account,
      market: MarketSnapshot(quotes: quotes, revision: 4),
      sort: HoldingsSort.pnlDescending,
    );
    expect(market.revision, 0);
    expect(projection.summary.investedPaise, 40000);
    expect(projection.summary.currentValuePaise, 35000);
    expect(projection.summary.pnlPaise, -5000);
    expect(projection.summary.pnlHundredths, -1250);
    expect(
      projection.rows.map((row) => row.pnlPaise).reduce((a, b) => a! + b!),
      projection.summary.pnlPaise,
    );
    expect(projection.rows.map((row) => row.symbol).toList(), [
      'HDFCBANK',
      'INFY',
    ]);
  });

  test(
    'P&L sort reorders when prices cross and keeps the symbol tie-break',
    () {
      final account = AccountSnapshot(
        cashPaise: 1,
        holdings: const {
          'TCS': Holding(symbol: 'TCS', quantity: 1, costBasisPaise: 10000),
          'ITC': Holding(symbol: 'ITC', quantity: 1, costBasisPaise: 10000),
        },
        orders: const [],
        revision: 1,
      );
      final first = projectHoldings(
        account: account,
        market: _priced({'TCS': 11000, 'ITC': 13000}),
        sort: HoldingsSort.pnlDescending,
      );
      expect(first.rows.map((row) => row.symbol).toList(), ['ITC', 'TCS']);

      final crossed = projectHoldings(
        account: account,
        market: _priced({'TCS': 14000, 'ITC': 12000}),
        sort: HoldingsSort.pnlDescending,
      );
      expect(crossed.rows.map((row) => row.symbol).toList(), ['TCS', 'ITC']);
      expect(crossed.rows.first.symbol, 'TCS');
      expect(crossed.rows.first.pnlPaise, 4000);

      final bySymbol = projectHoldings(
        account: account,
        market: crossed.rows.isEmpty
            ? _priced({'TCS': 14000, 'ITC': 12000})
            : _priced({'TCS': 14000, 'ITC': 12000}),
        sort: HoldingsSort.symbolAscending,
      );
      expect(bySymbol.rows.map((row) => row.symbol).toList(), ['ITC', 'TCS']);

      final byValue = projectHoldings(
        account: account,
        market: _priced({'TCS': 14000, 'ITC': 14000}),
        sort: HoldingsSort.valueDescending,
      );
      expect(byValue.rows.map((row) => row.symbol).toList(), ['ITC', 'TCS']);
    },
  );
}

extension on Quote {
  Quote copyForTest(int ltp) {
    return Quote(
      symbol: symbol,
      ltpPaise: ltp,
      referenceClosePaise: referenceClosePaise,
      previousLtpPaise: ltpPaise,
      timestamp: timestamp,
      sequence: sequence + 1,
    );
  }
}

MarketSnapshot _market(Map<String, int> ignored) {
  return seedMarketSnapshot(DateTime.utc(2026, 1, 1));
}

MarketSnapshot _priced(Map<String, int> prices) {
  final quotes = Map<String, Quote>.from(
    seedMarketSnapshot(DateTime.utc(2026, 1, 1)).quotes,
  );
  prices.forEach((symbol, price) {
    final current = quotes[symbol]!;
    quotes[symbol] = Quote(
      symbol: symbol,
      ltpPaise: price,
      referenceClosePaise: current.referenceClosePaise,
      previousLtpPaise: current.ltpPaise,
      timestamp: current.timestamp,
      sequence: 1,
    );
  });
  return MarketSnapshot(quotes: Map.unmodifiable(quotes), revision: 1);
}
