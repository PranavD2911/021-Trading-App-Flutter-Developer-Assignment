import 'package:equatable/equatable.dart';
import 'package:trading_app/core/constants/trading_constants.dart';
import 'package:trading_app/features/trading/domain/entities/holding.dart';
import 'package:trading_app/features/trading/domain/entities/order_record.dart';

class AccountSnapshot extends Equatable {
  const AccountSnapshot({
    required this.cashPaise,
    required this.holdings,
    required this.orders,
    required this.revision,
  });

  final int cashPaise;
  final Map<String, Holding> holdings;
  final List<OrderRecord> orders;
  final int revision;

  static const initial = AccountSnapshot(
    cashPaise: initialCashPaise,
    holdings: <String, Holding>{},
    orders: <OrderRecord>[],
    revision: 0,
  );

  Holding? holdingFor(String symbol) => holdings[symbol];

  int heldQuantity(String symbol) => holdings[symbol]?.quantity ?? 0;

  @override
  List<Object?> get props => [cashPaise, holdings, orders, revision];
}
