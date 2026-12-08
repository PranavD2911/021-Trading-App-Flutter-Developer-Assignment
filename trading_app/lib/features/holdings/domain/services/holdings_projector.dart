import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/features/holdings/domain/entities/holding_row_view.dart';
import 'package:trading_app/features/holdings/domain/entities/holdings_sort.dart';
import 'package:trading_app/features/market/domain/entities/market_snapshot.dart';
import 'package:trading_app/features/trading/domain/entities/account_snapshot.dart';
import 'package:trading_app/features/trading/domain/entities/holding.dart';

/// Builds rows and the summary from one account revision and one market revision.
HoldingsProjection projectHoldings({
  required AccountSnapshot account,
  required MarketSnapshot market,
  required HoldingsSort sort,
}) {
  if (account.holdings.isEmpty) {
    return HoldingsProjection(
      summary: HoldingsSummary.zero,
      rows: const [],
      accountRevision: account.revision,
      marketRevision: market.revision,
    );
  }

  var invested = 0;
  var quotesComplete = true;
  var currentValue = 0;
  final rows = <HoldingRowView>[];
  for (final holding in account.holdings.values) {
    invested += holding.costBasisPaise;
    final row = _row(holding, market);
    if (row.currentValuePaise == null) {
      quotesComplete = false;
    } else {
      currentValue += row.currentValuePaise!;
    }
    rows.add(row);
  }
  rows.sort((a, b) => _compare(a, b, sort));

  final HoldingsSummary summary;
  if (!quotesComplete) {
    summary = HoldingsSummary(
      investedPaise: invested,
      currentValuePaise: null,
      pnlPaise: null,
      pnlHundredths: null,
      quotesComplete: false,
    );
  } else {
    final pnl = currentValue - invested;
    summary = HoldingsSummary(
      investedPaise: invested,
      currentValuePaise: currentValue,
      pnlPaise: pnl,
      pnlHundredths: percentHundredths(pnl, invested),
      quotesComplete: true,
    );
  }

  return HoldingsProjection(
    summary: summary,
    rows: List<HoldingRowView>.unmodifiable(rows),
    accountRevision: account.revision,
    marketRevision: market.revision,
  );
}

HoldingRowView _row(Holding holding, MarketSnapshot market) {
  final quote = market.quoteFor(holding.symbol);
  final average = averageCostPaise(holding.costBasisPaise, holding.quantity);
  if (quote == null) {
    return HoldingRowView(
      symbol: holding.symbol,
      quantity: holding.quantity,
      averageCostPaise: average,
      costBasisPaise: holding.costBasisPaise,
      ltpPaise: null,
      currentValuePaise: null,
      pnlPaise: null,
      pnlHundredths: null,
    );
  }
  final current = multiplyMoney(holding.quantity, quote.ltpPaise);
  if (current == null) {
    return HoldingRowView(
      symbol: holding.symbol,
      quantity: holding.quantity,
      averageCostPaise: average,
      costBasisPaise: holding.costBasisPaise,
      ltpPaise: quote.ltpPaise,
      currentValuePaise: null,
      pnlPaise: null,
      pnlHundredths: null,
    );
  }
  final pnl = current - holding.costBasisPaise;
  return HoldingRowView(
    symbol: holding.symbol,
    quantity: holding.quantity,
    averageCostPaise: average,
    costBasisPaise: holding.costBasisPaise,
    ltpPaise: quote.ltpPaise,
    currentValuePaise: current,
    pnlPaise: pnl,
    pnlHundredths: percentHundredths(pnl, holding.costBasisPaise),
  );
}

int _compare(HoldingRowView a, HoldingRowView b, HoldingsSort sort) {
  switch (sort) {
    case HoldingsSort.pnlDescending:
      final pnl = _nullsLast(b.pnlPaise, a.pnlPaise);
      if (pnl != 0) {
        return pnl;
      }
      return a.symbol.compareTo(b.symbol);
    case HoldingsSort.symbolAscending:
      return a.symbol.compareTo(b.symbol);
    case HoldingsSort.valueDescending:
      final value = _nullsLast(b.currentValuePaise, a.currentValuePaise);
      if (value != 0) {
        return value;
      }
      return a.symbol.compareTo(b.symbol);
  }
}

int _nullsLast(int? left, int? right) {
  if (left == null && right == null) {
    return 0;
  }
  if (left == null) {
    return 1;
  }
  if (right == null) {
    return -1;
  }
  return left.compareTo(right);
}
