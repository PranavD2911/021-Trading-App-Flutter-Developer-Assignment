import 'package:equatable/equatable.dart';
import 'package:trading_app/features/trading/domain/entities/order_side.dart';

class PlaceOrderRequest extends Equatable {
  const PlaceOrderRequest({
    required this.requestId,
    required this.symbol,
    required this.side,
    required this.quantity,
  });

  final String requestId;
  final String symbol;
  final OrderSide side;
  final int quantity;

  @override
  List<Object?> get props => [requestId, symbol, side, quantity];
}
