import 'package:equatable/equatable.dart';
import 'package:trading_app/features/trading/domain/entities/order_record.dart';
import 'package:trading_app/features/trading/domain/entities/order_side.dart';

/// Immutable fill. Confirmation renders this and ignores later ticks.
class OrderReceipt extends Equatable {
  const OrderReceipt({
    required this.orderId,
    required this.symbol,
    required this.side,
    required this.quantity,
    required this.fillPricePaise,
    required this.totalPaise,
    required this.remainingCashPaise,
    required this.executedAt,
  });

  factory OrderReceipt.fromOrder(OrderRecord order) {
    return OrderReceipt(
      orderId: order.id,
      symbol: order.symbol,
      side: order.side,
      quantity: order.quantity,
      fillPricePaise: order.fillPricePaise,
      totalPaise: order.totalPaise,
      remainingCashPaise: order.resultingCashPaise,
      executedAt: order.executedAt,
    );
  }

  final String orderId;
  final String symbol;
  final OrderSide side;
  final int quantity;
  final int fillPricePaise;
  final int totalPaise;
  final int remainingCashPaise;
  final DateTime executedAt;

  @override
  List<Object?> get props => [
    orderId,
    symbol,
    side,
    quantity,
    fillPricePaise,
    totalPaise,
    remainingCashPaise,
    executedAt,
  ];
}
