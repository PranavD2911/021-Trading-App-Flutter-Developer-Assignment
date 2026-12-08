import 'package:equatable/equatable.dart';
import 'package:trading_app/features/trading/domain/entities/account_snapshot.dart';

sealed class OrdersEvent extends Equatable {
  const OrdersEvent();

  @override
  List<Object?> get props => const [];
}

final class OrdersAccountUpdated extends OrdersEvent {
  const OrdersAccountUpdated(this.account);

  final AccountSnapshot account;

  @override
  List<Object?> get props => [account];
}
