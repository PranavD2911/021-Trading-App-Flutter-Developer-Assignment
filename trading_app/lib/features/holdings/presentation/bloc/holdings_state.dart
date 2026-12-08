import 'package:equatable/equatable.dart';
import 'package:trading_app/features/holdings/domain/entities/holding_row_view.dart';
import 'package:trading_app/features/holdings/domain/entities/holdings_sort.dart';

class HoldingsState extends Equatable {
  const HoldingsState({
    required this.sort,
    required this.symbolOrder,
    required this.rows,
    required this.summary,
    required this.accountRevision,
    required this.marketRevision,
  });

  final HoldingsSort sort;
  final List<String> symbolOrder;
  final Map<String, HoldingRowView> rows;
  final HoldingsSummary summary;
  final int accountRevision;
  final int marketRevision;

  @override
  List<Object?> get props => [
    sort,
    symbolOrder,
    rows,
    summary,
    accountRevision,
    marketRevision,
  ];
}
