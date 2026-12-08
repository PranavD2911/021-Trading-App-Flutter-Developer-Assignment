import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trading_app/features/trading/domain/entities/account_snapshot.dart';
import 'package:trading_app/features/trading/domain/entities/order_record.dart';
import 'package:trading_app/features/trading/domain/repositories/account_repository.dart';
import 'package:trading_app/features/orders/presentation/bloc/orders_event.dart';
import 'package:trading_app/features/orders/presentation/bloc/orders_state.dart';

export 'package:trading_app/features/orders/presentation/bloc/orders_event.dart';
export 'package:trading_app/features/orders/presentation/bloc/orders_state.dart';

class OrdersBloc extends Bloc<OrdersEvent, OrdersState> {
  OrdersBloc(this._accounts)
    : super(OrdersState(orders: _accounts.current.orders)) {
    on<OrdersAccountUpdated>(_onAccount);
    scheduleMicrotask(() {
      if (isClosed) {
        return;
      }
      _subscription = _accounts.watch().listen((account) {
        if (!isClosed) {
          add(OrdersAccountUpdated(account));
        }
      });
    });
  }

  final AccountRepository _accounts;
  StreamSubscription<AccountSnapshot>? _subscription;

  void _onAccount(OrdersAccountUpdated event, Emitter<OrdersState> emit) {
    final orders = event.account.orders;
    if (_same(orders, state.orders)) {
      return;
    }
    emit(OrdersState(orders: orders));
  }

  bool _same(List<OrderRecord> a, List<OrderRecord> b) {
    if (identical(a, b)) {
      return true;
    }
    if (a.length != b.length) {
      return false;
    }
    for (var index = 0; index < a.length; index++) {
      if (a[index] != b[index]) {
        return false;
      }
    }
    return true;
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
