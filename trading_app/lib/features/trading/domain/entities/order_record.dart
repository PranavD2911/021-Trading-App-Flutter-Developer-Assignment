import 'package:equatable/equatable.dart';
import 'package:trading_app/features/trading/domain/entities/order_side.dart';

class OrderRecord extends Equatable {
  const OrderRecord({
    required this.id,
    required this.symbol,
    required this.side,
    required this.quantity,
    required this.fillPricePaise,
    required this.totalPaise,
    required this.executedAt,
    required this.resultingCashPaise,
    required this.seq,
  });

  final String id;
  final String symbol;
  final OrderSide side;
  final int quantity;
  final int fillPricePaise;
  final int totalPaise;
  final DateTime executedAt;
  final int resultingCashPaise;
  final int seq;

  @override
  List<Object?> get props => [
    id,
    symbol,
    side,
    quantity,
    fillPricePaise,
    totalPaise,
    executedAt,
    resultingCashPaise,
    seq,
  ];
}
