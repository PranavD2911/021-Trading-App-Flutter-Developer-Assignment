import 'package:equatable/equatable.dart';

class HoldingRowView extends Equatable {
  const HoldingRowView({
    required this.symbol,
    required this.quantity,
    required this.averageCostPaise,
    required this.costBasisPaise,
    required this.ltpPaise,
    required this.currentValuePaise,
    required this.pnlPaise,
    required this.pnlHundredths,
  });

  final String symbol;
  final int quantity;
  final int averageCostPaise;
  final int costBasisPaise;
  final int? ltpPaise;
  final int? currentValuePaise;
  final int? pnlPaise;
  final int? pnlHundredths;

  @override
  List<Object?> get props => [
    symbol,
    quantity,
    averageCostPaise,
    costBasisPaise,
    ltpPaise,
    currentValuePaise,
    pnlPaise,
    pnlHundredths,
  ];
}

class HoldingsSummary extends Equatable {
  const HoldingsSummary({
    required this.investedPaise,
    required this.currentValuePaise,
    required this.pnlPaise,
    required this.pnlHundredths,
    required this.quotesComplete,
  });

  static const zero = HoldingsSummary(
    investedPaise: 0,
    currentValuePaise: 0,
    pnlPaise: 0,
    pnlHundredths: null,
    quotesComplete: true,
  );

  final int investedPaise;
  final int? currentValuePaise;
  final int? pnlPaise;
  final int? pnlHundredths;
  final bool quotesComplete;

  @override
  List<Object?> get props => [
    investedPaise,
    currentValuePaise,
    pnlPaise,
    pnlHundredths,
    quotesComplete,
  ];
}

class HoldingsProjection extends Equatable {
  const HoldingsProjection({
    required this.summary,
    required this.rows,
    required this.accountRevision,
    required this.marketRevision,
  });

  final HoldingsSummary summary;
  final List<HoldingRowView> rows;
  final int accountRevision;
  final int marketRevision;

  @override
  List<Object?> get props => [summary, rows, accountRevision, marketRevision];
}
