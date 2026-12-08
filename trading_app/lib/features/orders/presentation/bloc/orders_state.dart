import 'package:equatable/equatable.dart';
import 'package:trading_app/features/trading/domain/entities/order_record.dart';

class OrdersState extends Equatable {
  const OrdersState({required this.orders});

  final List<OrderRecord> orders;

  @override
  List<Object?> get props => [orders];
}
